// File search for the launcher. Keeps every path under $HOME in memory and
// answers one line per request, so typing never waits for the disk.
//
//   q <id> <words>   search, only the newest pending one is answered
//   p <id> <path>    preview a file or folder
//   r                look at the disk again, in the background
//
// Search.qml builds it: rustc -O -o <cache>/finder finder.rs
use std::collections::HashMap;
use std::fmt::Write as _;
use std::fs;
use std::io::{self, BufRead, Read, Write};
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, AtomicUsize, Ordering};
use std::sync::{mpsc, Arc, Condvar, Mutex, RwLock};
use std::time::{Duration, Instant, SystemTime};

const RESULTS: usize = 9;
const SKIP: &[&str] = &[
    "node_modules", "__pycache__", "target", "venv", "site-packages", "Cache", "cache", "CacheStorage",
    "Code Cache", "GPUCache", "CachedData", "blob_storage", "IndexedDB", "Service Worker", "logs",
];

struct Entry {
    start: u32,
    len: u16,
    base: u16, // where the file name begins
    depth: u8,
    dir: bool,
}

#[derive(Default)]
struct Index {
    text: String,  // every path, relative to home, back to back
    lower: String, // the same in lower case, same offsets
    entries: Vec<Entry>,
    recent: Vec<(u64, String, bool)>,
}

impl Index {
    fn add(&mut self, path: &str, dir: bool) {
        if path.len() > u16::MAX as usize || self.text.len() + path.len() > u32::MAX as usize {
            return;
        }
        self.entries.push(Entry {
            start: self.text.len() as u32,
            len: path.len() as u16,
            base: path.rfind('/').map_or(0, |i| i + 1) as u16,
            depth: path.bytes().filter(|&b| b == b'/').count().min(255) as u8,
            dir,
        });
        self.text.push_str(path);
        self.lower.push_str(&path.to_ascii_lowercase());
    }

    fn merge(&mut self, other: Index) {
        let shift = self.text.len() as u32;
        self.text.push_str(&other.text);
        self.lower.push_str(&other.lower);
        self.entries.extend(other.entries.into_iter().map(|mut e| { e.start += shift; e }));
        self.recent.extend(other.recent);
    }

    fn get<'a>(&self, from: &'a str, e: &Entry) -> &'a str {
        &from[e.start as usize..e.start as usize + e.len as usize]
    }
}

fn age(meta: &fs::Metadata) -> u64 {
    meta.modified().ok().and_then(|t| SystemTime::now().duration_since(t).ok()).map_or(0, |d| d.as_secs())
}

fn walk(home: &Path) -> Index {
    let queue = Mutex::new(vec![PathBuf::new()]);
    let wake = Condvar::new();
    let busy = AtomicUsize::new(1); // folders queued or being read
    let mut index = Index::default();
    let threads = std::thread::available_parallelism().map_or(4, |n| n.get()).min(8);

    std::thread::scope(|scope| {
        let workers: Vec<_> = (0..threads)
            .map(|_| scope.spawn(|| {
                let mut found = Index::default();
                loop {
                    let folder = {
                        let mut waiting = queue.lock().unwrap();
                        loop {
                            if let Some(folder) = waiting.pop() { break folder; }
                            if busy.load(Ordering::SeqCst) == 0 { return found; }
                            waiting = wake.wait_timeout(waiting, Duration::from_millis(5)).unwrap().0;
                        }
                    };
                    let mut more = Vec::new();
                    let depth = folder.components().count();
                    for item in fs::read_dir(home.join(&folder)).into_iter().flatten().flatten() {
                        let name = item.file_name();
                        let (Some(name), Ok(kind)) = (name.to_str(), item.file_type()) else { continue };
                        // hidden things stay hidden, apart from your configs
                        if name.contains('\n') || (name.starts_with('.') && !(depth == 0 && name == ".config")) { continue; }
                        let path = folder.join(name);
                        let Some(text) = path.to_str() else { continue };
                        if kind.is_dir() && SKIP.contains(&name) { continue; }
                        found.add(text, kind.is_dir());
                        if kind.is_file() && depth <= 2 && !text.starts_with(".config") {
                            if let Ok(meta) = item.metadata() { found.recent.push((age(&meta), text.to_string(), false)); }
                        }
                        if kind.is_dir() { more.push(path); }
                    }
                    busy.fetch_add(more.len(), Ordering::SeqCst);
                    queue.lock().unwrap().extend(more);
                    busy.fetch_sub(1, Ordering::SeqCst);
                    wake.notify_all();
                }
            }))
            .collect();
        for worker in workers { index.merge(worker.join().unwrap()); }
    });
    index.recent.sort();
    index.recent.truncate(RESULTS);
    index
}

fn edge(text: &[u8], at: usize) -> bool { at == 0 || !text[at - 1].is_ascii_alphanumeric() }

// How well one word fits, 0 for not at all.
fn fit(word: &str, path: &str, base: usize) -> i32 {
    let name = &path[base..];
    if let Some(at) = name.find(word) {
        let rest = &name[at + word.len()..];
        return match () {
            _ if at == 0 && (rest.is_empty() || rest.starts_with('.')) => 1000,
            _ if at == 0 => 800,
            _ if edge(name.as_bytes(), at) => 650,
            _ => 450,
        };
    }
    if path.contains(word) { return 200; }
    // letters in order, close together
    if word.len() < 3 { return 0; }
    let bytes = name.as_bytes();
    let (mut at, mut first, mut edges) = (0, None, 0);
    for letter in word.bytes() {
        let Some(next) = bytes[at..].iter().position(|&b| b == letter) else { return 0 };
        at += next;
        first.get_or_insert(at);
        if edge(bytes, at) { edges += 1; }
        at += 1;
    }
    let spread = at - first.unwrap_or(0);
    if spread > word.len() * 3 { return 0; }
    100 + edges * 25 - (spread - word.len()) as i32 * 5
}

fn search(index: &Index, home: &Path, query: &str) -> Vec<(String, bool)> {
    let query = query.to_ascii_lowercase();
    let words: Vec<&str> = query.split_whitespace().collect();
    if words.is_empty() {
        return index.recent.iter().map(|(_, path, dir)| (path.clone(), *dir)).collect();
    }
    let threads = std::thread::available_parallelism().map_or(4, |n| n.get()).min(8);
    let size = index.entries.len() / threads + 1;
    let mut best: Vec<(i32, &Entry)> = std::thread::scope(|scope| {
        let workers: Vec<_> = index.entries.chunks(size).map(|part| {
            let words = &words;
            scope.spawn(move || {
                let mut top: Vec<(i32, &Entry)> = Vec::with_capacity(1024);
                let mut floor = 0;
                'next: for entry in part {
                    let path = index.get(&index.lower, entry);
                    let mut score = 0;
                    for word in words {
                        let one = fit(word, path, entry.base as usize);
                        if one == 0 { continue 'next; }
                        score += one;
                    }
                    score = score / words.len() as i32 - entry.depth as i32 * 12
                        - (entry.len - entry.base).min(100) as i32 + if entry.dir { 20 } else { 0 }
                        - if path.starts_with('.') { 40 } else { 0 };
                    if score <= floor { continue; }
                    top.push((score, entry));
                    if top.len() == 1024 {
                        top.sort_unstable_by_key(|t| -t.0);
                        top.truncate(64);
                        floor = top[63].0;
                    }
                }
                top.sort_unstable_by_key(|t| -t.0);
                top.truncate(64);
                top
            })
        }).collect();
        workers.into_iter().flat_map(|w| w.join().unwrap()).collect()
    });
    best.sort_unstable_by_key(|t| -t.0);
    best.truncate(64);

    // of the good ones, prefer what was touched lately, and drop what is gone
    let mut found: Vec<(i32, &str, bool)> = best.iter().filter_map(|(score, entry)| {
        let path = index.get(&index.text, entry);
        let days = age(&fs::symlink_metadata(home.join(path)).ok()?) / 86400;
        let fresh = match days { 0 => 120, 1..=6 => 70, 7..=30 => 30, _ => 0 };
        Some((score + fresh, path, entry.dir))
    }).collect();
    found.sort_by(|a, b| b.0.cmp(&a.0).then(a.1.len().cmp(&b.1.len())));
    found.into_iter().take(RESULTS).map(|(_, path, dir)| (path.to_string(), dir)).collect()
}

fn quote(text: &str) -> String {
    let mut out = String::from("\"");
    for c in text.chars() {
        match c {
            '"' => out.push_str("\\\""),
            '\\' => out.push_str("\\\\"),
            '\n' => out.push_str("\\n"),
            '\t' => out.push_str("    "),
            c if (c as u32) < 0x20 || c == '\u{7f}' => {}
            c => out.push(c),
        }
    }
    out.push('"');
    out
}

fn preview(path: &str) -> String {
    let Ok(meta) = fs::metadata(path) else { return "\"kind\":\"gone\"".into() };
    let mut kind = "other";
    let mut text = String::new();
    if meta.is_dir() {
        kind = "folder";
        let mut names: Vec<(bool, String)> = fs::read_dir(path).into_iter().flatten().flatten()
            .map(|e| (!e.path().is_dir(), e.file_name().to_string_lossy().into_owned()))
            .filter(|(_, name)| !name.starts_with('.')).take(2000).collect();
        names.sort();
        let _ = write!(text, "{} items\n\n", names.len());
        for (file, name) in names.iter().take(40) {
            let _ = writeln!(text, "{}{}", name, if *file { "" } else { "/" });
        }
    } else if meta.is_file() {
        let mut start = Vec::new();
        if let Ok(file) = fs::File::open(path) { let _ = file.take(6000).read_to_end(&mut start); }
        if !start.contains(&0) {
            let good = match std::str::from_utf8(&start) {
                Ok(all) => all,
                Err(e) if e.valid_up_to() + 4 > start.len() => std::str::from_utf8(&start[..e.valid_up_to()]).unwrap(),
                Err(_) => "",
            };
            if !good.is_empty() {
                kind = "text";
                for line in good.lines().take(60) {
                    text.extend(line.chars().take(160));
                    text.push('\n');
                }
            }
        }
    }
    format!("\"kind\":\"{}\",\"size\":{},\"age\":{},\"text\":{}", kind, meta.len(), age(&meta), quote(&text))
}

fn main() {
    let home = PathBuf::from(std::env::var_os("HOME").expect("HOME"));
    let index = Arc::new(RwLock::new(Index::default()));
    let walking = Arc::new(AtomicBool::new(false));
    let (send, receive) = mpsc::channel::<String>();

    let refresh = {
        let (home, index, walking, send) = (home.clone(), index.clone(), walking.clone(), send.clone());
        move || {
            if walking.swap(true, Ordering::SeqCst) { return; }
            let (home, index, walking, send) = (home.clone(), index.clone(), walking.clone(), send.clone());
            std::thread::spawn(move || {
                let start = Instant::now();
                let fresh = walk(&home);
                let count = fresh.entries.len();
                let old = std::mem::replace(&mut *index.write().unwrap(), fresh);
                drop(old);
                walking.store(false, Ordering::SeqCst);
                let _ = send.send(format!("i {} {}", count, start.elapsed().as_millis()));
            });
        }
    };
    refresh();
    std::thread::spawn(move || {
        for line in io::stdin().lock().lines() {
            let Ok(line) = line else { break };
            if send.send(line).is_err() { break }
        }
        std::process::exit(0); // the shell is gone
    });

    let mut out = io::stdout().lock();
    while let Ok(first) = receive.recv() {
        // while we were busy more may have been typed, only the last one counts
        let mut newest: HashMap<char, String> = HashMap::new();
        for line in std::iter::once(first).chain(receive.try_iter()) {
            if let Some(what) = line.chars().next() { newest.insert(what, line); }
        }
        if let Some(line) = newest.get("i".chars().next().as_ref().unwrap()) {
            let mut parts = line.split(' ').skip(1);
            let _ = writeln!(out, "{{\"indexed\":{},\"ms\":{}}}", parts.next().unwrap(), parts.next().unwrap());
        }
        if newest.contains_key(&'r') { refresh(); }
        for what in ['q', 'p'] {
            let Some(line) = newest.get(&what) else { continue };
            let mut parts = line.splitn(3, ' ').skip(1);
            let (id, rest) = (parts.next().unwrap_or("0"), parts.next().unwrap_or(""));
            let Ok(id) = id.parse::<u64>() else { continue };
            if what == 'p' {
                let _ = writeln!(out, "{{\"preview\":{},{}}}", id, preview(rest));
                continue;
            }
            let start = Instant::now();
            let found = search(&index.read().unwrap(), &home, rest);
            let files: Vec<String> = found.iter()
                .map(|(path, dir)| format!("{{\"path\":{},\"dir\":{}}}", quote(path), dir)).collect();
            let _ = writeln!(out, "{{\"query\":{},\"us\":{},\"files\":[{}]}}", id, start.elapsed().as_micros(), files.join(","));
        }
        let _ = out.flush();
    }
}
