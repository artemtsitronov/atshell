import QtQuick
import QtQuick.Shapes

Item {
  id: root
  property int index: 0
  property int cell: 30
  property bool shown: false
  property color color: "white"
  property real strength: 0.45

  // tuning
  property real headSpeed: 22     // higher = snappier
  property real tailSpeed: 13     // lower = longer tail
  property real big: 13           // radius at rest
  property real small: 7          // radius when stretched

  property real lead: 0
  property real follow: 0
  property real leadV: 0
  property real followV: 0

  property real presence: shown ? 1 : 0
  Behavior on presence { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

  readonly property real t: {
    const s = Math.min(1, Math.abs(lead - follow))
    return s * s * (3 - 2 * s)    // eases in and out of the stretch
  }
  readonly property real r1: (big - 2 * t) * presence                // head
  readonly property real r2: (big - (big - small) * t) * presence    // tail
  readonly property real neck: (big - (big - small) * t) * presence
  readonly property real y1: lead * cell + cell / 2
  readonly property real y2: follow * cell + cell / 2
  readonly property real cx: width / 2
  readonly property real curve: 2 * neck - (r1 + r2) / 2

  // appear in place instead of flying in from the old spot
  function snap() {
    if (presence < 0.05) { lead = index; follow = index; leadV = 0; followV = 0 }
  }
  onIndexChanged: snap()
  onShownChanged: if (shown) snap()

  // critically damped spring: smooth, no overshoot
  function step(x, v, w, dt) {
    const d = x - index
    const e = Math.exp(-w * dt)
    const k = (v + w * d) * dt
    return [index + (d + k) * e, (v - w * k) * e]
  }

  FrameAnimation {
    running: root.presence > 0
    onTriggered: {
      const a = root.step(root.lead, root.leadV, root.headSpeed, frameTime)
      root.lead = a[0]; root.leadV = a[1]
      const b = root.step(root.follow, root.followV, root.tailSpeed, frameTime)
      root.follow = b[0]; root.followV = b[1]
    }
  }

  Item {
    anchors.fill: parent
    opacity: root.strength * root.presence
    layer.enabled: true           // one flat shape, no darker overlaps

    Rectangle {
      x: root.cx - root.r1; y: root.y1 - root.r1
      width: root.r1 * 2; height: width; radius: root.r1
      color: root.color
    }
    Rectangle {
      x: root.cx - root.r2; y: root.y2 - root.r2
      width: root.r2 * 2; height: width; radius: root.r2
      color: root.color
    }

    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer

      ShapePath {
        strokeWidth: -1
        fillColor: root.color
        startX: root.cx - root.r1; startY: root.y1

        PathQuad {
          x: root.cx - root.r2; y: root.y2
          controlX: root.cx - root.curve; controlY: (root.y1 + root.y2) / 2
        }
        PathLine { x: root.cx + root.r2; y: root.y2 }
        PathQuad {
          x: root.cx + root.r1; y: root.y1
          controlX: root.cx + root.curve; controlY: (root.y1 + root.y2) / 2
        }
        PathLine { x: root.cx - root.r1; y: root.y1 }
      }
    }
  }
}
