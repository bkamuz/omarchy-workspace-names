import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "names-model.js" as Names

BarWidget {
  id: root
  moduleName: "kamuz.workspace-names"

  // look plugin --set displayName=Mail shows a named state without editing.
  property string displayName: ""
  property var names: ({})
  property bool editing: false
  property int editingId: -1
  property bool storeReady: false

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property int slots: 10
  readonly property var monitor: {
    var window = root.QsWindow.window
    var screen = window ? window.screen : null
    return screen ? Hyprland.monitorFor(screen) : Hyprland.focusedMonitor
  }
  readonly property int workspaceId: {
    if (!monitor || !monitor.activeWorkspace) return -1
    var id = monitor.activeWorkspace.id
    return id > 0 ? id : -1
  }
  readonly property int slot: Names.slotOf(workspaceId)
  readonly property string fallbackName: slot > 0
    ? strings.t("defaultName").arg(Commons.I18n.formatNumber(slot))
    : ""
  readonly property string liveName: Names.displayName(names, workspaceId, fallbackName)
  readonly property string shownName: displayName !== ""
    ? Names.sanitizeName(displayName)
    : liveName
  readonly property string tooltipLabel: {
    var custom = Names.nameFor(names, workspaceId)
    if (custom !== "") return strings.t("tooltipNamed").arg(Names.neutralizeMarkup(custom))
    return strings.t("tooltip")
  }

  readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/omarchy"
  readonly property string storePath: stateDir + "/workspace-names.json"

  visible: shownName !== ""
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  function close() {
    cancelEdit()
  }

  function startEdit() {
    if (workspaceId < 1 || displayName !== "") return
    editingId = workspaceId
    editing = true
  }

  function cancelEdit() {
    editing = false
    editingId = -1
  }

  function commitEdit(value) {
    if (editingId < 1) {
      cancelEdit()
      return
    }
    names = Names.withName(names, editingId, value)
    namesFile.setText(Names.serializeStore(names))
    cancelEdit()
  }

  onWorkspaceIdChanged: {
    if (editing && workspaceId !== editingId) cancelEdit()
  }

  Process {
    id: mkdirProc
    command: ["mkdir", "-p", root.stateDir]
    running: true
    onExited: {
      root.storeReady = true
      namesFile.reload()
    }
  }

  FileView {
    id: namesFile
    path: root.storeReady ? root.storePath : ""
    watchChanges: true
    atomicWrites: true
    printErrors: false
    onLoaded: root.names = Names.parseStore(text())
    onLoadFailed: root.names = ({})
    onFileChanged: reload()
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    // A vertical bar is one icon wide, so the name moves into the tooltip
    // and the mark stays a tag glyph.
    text: root.vertical ? "󰓹" : root.shownName
    tooltipText: root.vertical
      ? strings.t(Names.nameFor(root.names, root.workspaceId) !== "" ? "tooltipNamed" : "tooltipVertical").arg(Names.neutralizeMarkup(root.shownName))
      : root.tooltipLabel
    horizontalMargin: 8
    verticalPadding: 6
    // The rename field draws the same label on top of the bar. Leave the
    // slot in place, and hide this copy so the name is not painted twice.
    labelVisible: !root.editing
    keepSpace: root.editing
    fixedWidth: root.vertical ? root.barSize : -1
    fixedHeight: root.vertical ? Style.bar.iconSlot : root.barSize
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton) root.startEdit()
    }
  }

  NameEditor {
    id: editor
    anchorItem: root
    bar: root.bar
    open: root.editing
    draft: root.liveName
    onCommitted: function(name) { root.commitEdit(name) }
    onCancelled: root.cancelEdit()
  }
}
