import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "hitusss.resources"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  property real cpu: NaN
  property real gpu: NaN
  property real ram: NaN
  property real cpuTemp: NaN
  property real gpuTemp: NaN
  property real ramUsed: 0
  property real ramTotal: 0
  property real vramUsed: 0
  property real vramTotal: 0
  property var disks: []
  property var previousCpu: null
  property bool popupOpen: false

  readonly property var mainDisk: disks.find(function(entry) { return entry.mount === "/" })
  readonly property real disk: mainDisk ? mainDisk.percent : NaN

  function close() { popupOpen = false }

  function rounded(value) {
    return isNaN(value) ? "–" : Commons.I18n.formatNumber(Math.round(value))
  }

  function reading(glyph, value) {
    return vertical ? glyph + "\n" + rounded(value) : glyph + " " + (rounded(value) + "%").padEnd(3)
  }

  function diskReading(glyph) {
    if (vertical || !mainDisk) return reading(glyph, disk)
    return glyph + " " + strings.t("disk.bar")
      .arg(rounded(mainDisk.used / 1073741824))
      .arg(rounded(mainDisk.total / 1073741824))
      .arg(rounded(mainDisk.percent))
  }

  function gigabytes(used, total, bytesPerGigabyte) {
    return strings.t("used")
      .arg(Commons.I18n.formatNumber(used / bytesPerGigabyte, 1))
      .arg(Commons.I18n.formatNumber(total / bytesPerGigabyte, 1))
  }

  function celsius(value) {
    return isNaN(value) ? "" : Commons.I18n.formatNumber(Math.round(value)) + " °C"
  }

  function readCpu(content) {
    var fields = content.split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number)
    var total = fields.reduce(function(sum, field) { return sum + field }, 0)
    var idle = fields[3] + fields[4]
    if (previousCpu && total > previousCpu.total)
      cpu = 100 * (1 - (idle - previousCpu.idle) / (total - previousCpu.total))
    previousCpu = { total: total, idle: idle }
  }

  function readMemory(content) {
    var total = Number((content.match(/^MemTotal:\s+(\d+)/m) || [])[1])
    var available = Number((content.match(/^MemAvailable:\s+(\d+)/m) || [])[1])
    if (!total || isNaN(available)) return
    ramTotal = total
    ramUsed = total - available
    ram = 100 * ramUsed / total
  }

  function readGpu(line) {
    var fields = line.split(",").map(Number)
    if (fields.length !== 4) return
    gpu = fields[0]
    gpuTemp = fields[1]
    vramUsed = fields[2]
    vramTotal = fields[3]
  }

  function readDisks(content) {
    var seen = {}
    var found = []
    content.split("\n").forEach(function(line) {
      var match = line.match(/^(\/dev\/\S+)\s+(\d+)\s+(\d+)\s+\d+\s+(\d+)%\s+(\/.*)$/)
      if (!match) return
      var mount = match[5]
      if (mount !== "/" && (seen[match[1]] || mount.startsWith("/boot"))) return
      seen[match[1]] = true
      found.push({ mount: mount, total: Number(match[2]), used: Number(match[3]), percent: Number(match[4]) })
    })
    disks = found
  }

  component Reading: Text {
    required property real percent
    textFormat: Text.PlainText
    color: loadColors.at(percent)
    font.family: button.fontFamily
    font.pixelSize: button.fontSize
    renderType: Text.NativeRendering
    horizontalAlignment: Text.AlignHCenter
  }

  LoadColors { id: loadColors; normal: button.foreground }

  FontMetrics {
    id: metrics
    font.family: button.fontFamily
    font.pixelSize: button.fontSize
  }

  TextMetrics { id: gap; font: metrics.font; text: "  " }

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  FileView {
    id: cpuFile
    path: "/proc/stat"
    onLoaded: root.readCpu(text())
  }

  FileView {
    id: memoryFile
    path: "/proc/meminfo"
    onLoaded: root.readMemory(text())
  }

  FileView {
    id: cpuTempFile
    onLoaded: root.cpuTemp = Number(text()) / 1000
  }

  Process {
    running: true
    command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do case $(cat $h/name) in coretemp|k10temp) echo $h/temp1_input; exit;; esac; done"]
    stdout: StdioCollector { onStreamFinished: cpuTempFile.path = text.trim() }
  }

  Process {
    id: gpuProcess
    running: true
    command: ["nvidia-smi", "--query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total", "--format=csv,noheader,nounits", "--id=0", "--loop=2"]
    stdout: SplitParser { onRead: function(line) { root.readGpu(line) } }
    onExited: {
      root.gpu = NaN
      root.gpuTemp = NaN
      gpuRestart.start()
    }
  }

  Timer {
    id: gpuRestart
    interval: 30000
    onTriggered: gpuProcess.running = true
  }

  Process {
    id: diskProcess
    command: ["df", "-P", "-B1", "--local"]
    stdout: StdioCollector { onStreamFinished: root.readDisks(text) }
  }

  Timer {
    interval: 2000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: {
      cpuFile.reload()
      memoryFile.reload()
      if (cpuTempFile.path != "") cpuTempFile.reload()
    }
  }

  Timer {
    interval: 30000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: diskProcess.running = true
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    hasVisualContent: true
    fixedWidth: root.vertical ? -1 : readings.implicitWidth + scaledHorizontalMargin * 2
    fixedHeight: root.vertical ? readings.implicitHeight + scaledVerticalPadding * 2 : -1
    tooltipText: root.popupOpen ? "" : strings.t("tooltip")
      .arg(root.rounded(root.cpu))
      .arg(root.rounded(root.gpu))
      .arg(root.rounded(root.ram))
      .arg(root.rounded(root.disk))
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) {
        root.close()
        if (root.bar) root.bar.run("omarchy-launch-or-focus-tui btop")
      } else {
        root.popupOpen = !root.popupOpen
        if (root.popupOpen) diskProcess.running = true
      }
    }

    Grid {
      id: readings
      anchors.centerIn: parent
      anchors.verticalCenterOffset: root.vertical
        ? 0
        : (metrics.descent - metrics.ascent + metrics.tightBoundingRect("0").height) / 2
      columns: root.vertical ? 1 : 4
      columnSpacing: gap.advanceWidth
      horizontalItemAlignment: Grid.AlignHCenter
      scale: button.pressScale

      Reading { percent: root.cpu; text: root.reading("󰍛", percent) }
      Reading { percent: root.gpu; text: root.reading("󰢮", percent) }
      Reading { percent: root.ram; text: root.reading("", percent) }
      Reading { percent: root.disk; text: root.diskReading("󰋊") }
    }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(280))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(14)

      Meter {
        width: parent.width
        label: strings.t("cpu")
        percent: root.cpu
        detail: root.celsius(root.cpuTemp)
      }
      Meter {
        width: parent.width
        label: strings.t("gpu")
        percent: root.gpu
        detail: isNaN(root.gpu) ? "" : root.celsius(root.gpuTemp) + "\n"
          + strings.t("gpu.memory")
              .arg(Commons.I18n.formatNumber(root.vramUsed / 1024, 1))
              .arg(Commons.I18n.formatNumber(root.vramTotal / 1024, 1))
      }
      Meter {
        width: parent.width
        label: strings.t("ram")
        percent: root.ram
        detail: root.ramTotal ? root.gigabytes(root.ramUsed, root.ramTotal, 1048576) : ""
      }
      Repeater {
        model: root.disks
        Meter {
          required property var modelData
          width: column.width
          label: modelData.mount === "/" ? strings.t("disk") : strings.t("disk.mount").arg(modelData.mount.split("/").pop())
          percent: modelData.percent
          detail: root.gigabytes(modelData.used, modelData.total, 1073741824)
        }
      }
    }
  }
}
