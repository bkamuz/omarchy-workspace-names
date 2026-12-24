import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons

// In-place rename field. The bar surface never takes keyboard focus, so this
// overlay sits on the name, takes the keys, and writes the same label the
// widget was already showing.
PanelWindow {
  id: root

  required property Item anchorItem
  required property QtObject bar
  property bool open: false
  property string draft: ""
  property color foreground: bar ? bar.barForeground : Commons.Color.foreground
  // The bar can be transparent, so its background token may be a dark fill
  // while the visible text follows the wallpaper. Tint with the text color
  // instead, so the field stays readable on both light and dark bars.
  readonly property color fieldFill: Qt.rgba(foreground.r, foreground.g, foreground.b, 0.12)
  readonly property color fieldSelection: Qt.rgba(foreground.r, foreground.g, foreground.b, 0.28)
  property string fontFamily: bar ? bar.fontFamily : Style.font.family

  signal committed(string name)
  signal cancelled()

  readonly property var anchorWindow: anchorItem ? anchorItem.QsWindow.window : null
  property double openedAt: 0

  function commit() {
    if (!root.open) return
    root.committed(field.text)
  }

  function cancel() {
    if (!root.open) return
    root.cancelled()
  }

  screen: anchorWindow ? anchorWindow.screen : null
  visible: open
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore

  WlrLayershell.namespace: "omarchy-workspace-name-editor"
  WlrLayershell.layer: WlrLayer.Overlay
  // Exclusive for the whole edit: the bar itself never takes keys, and
  // OnDemand left typing on the previously focused window.
  WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

  anchors {
    top: true
    bottom: true
    left: true
    right: true
  }

  mask: Region {
    width: root.screen ? root.screen.width : 0
    height: root.screen ? root.screen.height : 0
  }

  TransformWatcher {
    id: anchorWatcher
    a: anchorWindow ? anchorWindow.contentItem : null
    b: root.anchorItem
  }

  readonly property point anchorScreenPos: {
    const _ = anchorWatcher.transform
    if (!anchorItem || !anchorWindow) return Qt.point(0, 0)
    return anchorItem.mapToItem(anchorWindow.contentItem, 0, 0)
  }

  readonly property real barThickness: !bar ? 0
    : (typeof bar.barSizeFor === "function" && screen ? bar.barSizeFor(screen.name) : bar.barSize)
  readonly property string barPos: bar ? bar.position : "top"

  readonly property real fieldWidth: Math.max(
    anchorItem ? anchorItem.width : 0,
    Math.ceil(field.contentWidth) + Style.space(16),
    Style.space(48)
  )
  readonly property real fieldHeight: barThickness > 0 ? barThickness : (anchorItem ? anchorItem.height : Style.bar.sizeHorizontal)

  readonly property point fieldOrigin: {
    var x = anchorScreenPos.x
    var y = anchorScreenPos.y
    if (barPos === "bottom" && screen) y = screen.height - fieldHeight
    else if (barPos === "top") y = 0
    else if (barPos === "left") x = 0
    else if (barPos === "right" && screen) x = screen.width - fieldHeight
    if (screen) {
      x = Math.max(0, Math.min(x, screen.width - fieldWidth))
      y = Math.max(0, Math.min(y, screen.height - fieldHeight))
    }
    return Qt.point(Math.round(x), Math.round(y))
  }

  onOpenChanged: {
    if (open) {
      openedAt = Date.now()
      field.text = root.draft
      Qt.callLater(function() {
        if (!root.open) return
        field.forceActiveFocus()
        field.selectAll()
      })
      if (bar && typeof bar.requestPopout === "function") bar.requestPopout(root)
    } else if (bar && bar.activePopout === root && typeof bar.releasePopout === "function") {
      bar.releasePopout(root)
    }
  }

  MouseArea {
    anchors.fill: parent
    onClicked: {
      // The click that opened the editor can land here as the overlay maps.
      if (Date.now() - root.openedAt < 250) return
      root.commit()
    }
  }

  Rectangle {
    x: root.fieldOrigin.x
    y: root.fieldOrigin.y
    width: root.fieldWidth
    height: root.fieldHeight
    color: root.fieldFill

    MouseArea {
      anchors.fill: parent
      onClicked: field.forceActiveFocus()
    }

    FontMetrics {
      id: fieldMetrics
      font.family: root.fontFamily
      font.pixelSize: Style.font.body
    }

    // TextInput paints selected glyphs a second time, shifted, at this
    // display scale. The label is drawn by Text; the input keeps the keys
    // and the selection, and stays invisible.
    Rectangle {
      visible: field.selectionStart !== field.selectionEnd
      color: root.fieldSelection
      x: shown.x
      y: shown.y
      width: Math.min(shown.contentWidth, shown.width)
      height: shown.height
    }

    Text {
      id: shown
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.leftMargin: Style.spaceReal(8)
      anchors.rightMargin: Style.spaceReal(8)
      // Same figure-height centering as the bar label, so the name stays put.
      anchors.verticalCenterOffset: (fieldMetrics.descent - fieldMetrics.ascent + fieldMetrics.tightBoundingRect("0").height) / 2
      text: field.text
      textFormat: Text.PlainText
      color: root.foreground
      font.family: root.fontFamily
      font.pixelSize: Style.font.body
      renderType: Text.NativeRendering
      elide: Text.ElideRight
      clip: true
    }

    Rectangle {
      visible: root.open && field.activeFocus && field.selectionStart === field.selectionEnd
      color: root.foreground
      width: 1
      height: Math.max(1, field.cursorRectangle.height)
      x: field.x + field.cursorRectangle.x
      y: field.y + field.cursorRectangle.y
    }

    TextInput {
      id: field
      anchors.fill: shown
      opacity: 0
      color: root.foreground
      font.family: root.fontFamily
      font.pixelSize: Style.font.body
      renderType: Text.NativeRendering
      selectByMouse: true
      maximumLength: 32
      focus: root.open
      onAccepted: root.commit()
      Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Escape) {
          event.accepted = true
          root.cancel()
        } else if (event.modifiers & (Qt.AltModifier | Qt.MetaModifier)) {
          event.accepted = true
        }
      }
    }
  }
}
