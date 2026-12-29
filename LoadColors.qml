import QtQuick
import qs.Commons

QtObject {
  id: root

  required property color normal
  readonly property bool onDarkBackground: normal.hslLightness > 0.5
  readonly property var stops: [
    { percent: 40, color: normal },
    { percent: 60, color: Qt.color(onDarkBackground ? "#f5d547" : "#8a6a00") },
    { percent: 80, color: Qt.color(onDarkBackground ? "#ff9a3c" : "#b34700") },
    { percent: 95, color: Qt.color(onDarkBackground ? "#ff5252" : "#c01c28") }
  ]

  function at(percent) {
    if (isNaN(percent)) return normal
    var upper = stops.findIndex(function(stop) { return percent < stop.percent })
    if (upper === 0) return normal
    if (upper === -1) return stops[stops.length - 1].color
    var from = stops[upper - 1]
    var to = stops[upper]
    return Util.mix(from.color, to.color, (percent - from.percent) / (to.percent - from.percent))
  }
}
