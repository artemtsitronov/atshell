#!/usr/bin/env python3
"""BlueZ pairing agent for the shell, run by Blue.qml.

Prints one JSON object per line when BlueZ asks something and reads one JSON
object per line with the answer: {"id": 1, "ok": true, "value": "1234"}.
"""
import json
import sys

import dbus
import dbus.mainloop.glib
import dbus.service
from gi.repository import GLib

PATH = "/quickshell/agent"
AGENT = "org.bluez.Agent1"


class Rejected(dbus.DBusException):
    _dbus_error_name = "org.bluez.Error.Rejected"


def say(**message):
    print(json.dumps(message), flush=True)


class Agent(dbus.service.Object):
    count = 0
    pending = None      # (id, convert, reply, error)

    def ask(self, kind, device, reply, error, convert=lambda value: None, **extra):
        self.drop()
        self.count += 1
        self.pending = (self.count, convert, reply, error)
        say(kind=kind, id=self.count, device=str(device), **extra)

    def answer(self, message):
        if not self.pending or message.get("id") != self.pending[0]:
            return
        _, convert, reply, error = self.pending
        self.pending = None
        if not message.get("ok"):
            error(Rejected("Rejected"))
            return
        try:
            value = convert(message.get("value", ""))
        except ValueError:
            error(Rejected("Not a number"))
            return
        reply() if value is None else reply(value)

    def drop(self):
        if self.pending:
            self.pending[3](Rejected("Canceled"))
            self.pending = None

    later = dict(async_callbacks=("reply", "error"))

    @dbus.service.method(AGENT, "ou", "", **later)
    def RequestConfirmation(self, device, passkey, reply, error):
        self.ask("confirm", device, reply, error, code="%06d" % passkey)

    @dbus.service.method(AGENT, "o", "", **later)
    def RequestAuthorization(self, device, reply, error):
        self.ask("allow", device, reply, error)

    @dbus.service.method(AGENT, "os", "", **later)
    def AuthorizeService(self, device, uuid, reply, error):
        self.ask("allow", device, reply, error)

    @dbus.service.method(AGENT, "o", "s", **later)
    def RequestPinCode(self, device, reply, error):
        self.ask("enter", device, reply, error, convert=str)

    @dbus.service.method(AGENT, "o", "u", **later)
    def RequestPasskey(self, device, reply, error):
        self.ask("enter", device, reply, error, convert=lambda v: dbus.UInt32(int(v)))

    @dbus.service.method(AGENT, "ouq", "")
    def DisplayPasskey(self, device, passkey, entered):
        say(kind="show", id=0, device=str(device), code="%06d" % passkey)

    @dbus.service.method(AGENT, "os", "")
    def DisplayPinCode(self, device, pincode):
        say(kind="show", id=0, device=str(device), code=str(pincode))

    @dbus.service.method(AGENT, "", "")
    def Cancel(self):
        self.pending = None
        say(kind="done")

    @dbus.service.method(AGENT, "", "")
    def Release(self):
        pass


def main():
    dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
    bus = dbus.SystemBus()
    agent = Agent(bus, PATH)
    loop = GLib.MainLoop()

    # again whenever bluetoothd restarts
    def register(owner):
        if not owner:
            return
        manager = dbus.Interface(bus.get_object("org.bluez", "/org/bluez"), "org.bluez.AgentManager1")
        try:
            manager.RegisterAgent(PATH, "KeyboardDisplay")
            manager.RequestDefaultAgent(PATH)
        except dbus.DBusException as problem:
            print(problem, file=sys.stderr, flush=True)

    bus.watch_name_owner("org.bluez", register)

    def read(source, condition):
        line = sys.stdin.readline()
        if not line:        # the shell is gone
            loop.quit()
            return False
        try:
            agent.answer(json.loads(line))
        except ValueError:
            pass
        return True

    GLib.io_add_watch(sys.stdin, GLib.PRIORITY_DEFAULT, GLib.IO_IN | GLib.IO_HUP, read)
    loop.run()


main()
