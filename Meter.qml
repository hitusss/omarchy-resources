import QtQuick
import qs.Commons
import qs.Commons as Commons

Column {
  id: root

  property string label: ""
  property real percent: NaN
  property string detail: ""
  readonly property color fill: loadColors.at(percent)

  LoadColors { id: loadColors; normal: Commons.Color.popups.text }

  spacing: Style.space(4)

  Item {
    width: parent.width
    height: name.implicitHeight

    Text {
      id: name
      anchors.left: parent.left
      anchors.right: value.left
      elide: Text.ElideRight
      textFormat: Text.PlainText
      text: root.label
      color: Commons.Color.popups.text
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      font.bold: true
    }
    Text {
      id: value
      anchors.right: parent.right
      textFormat: Text.PlainText
      text: isNaN(root.percent) ? "–" : Commons.I18n.formatNumber(Math.round(root.percent)) + "%"
      color: root.fill
      font.family: Style.font.family
      font.pixelSize: Style.font.body
    }
  }

  Rectangle {
    width: parent.width
    height: Style.space(4)
    radius: height / 2
    color: Qt.alpha(Commons.Color.popups.text, 0.15)

    Rectangle {
      anchors.left: parent.left
      height: parent.height
      radius: parent.radius
      width: parent.width * Math.max(0, Math.min(100, root.percent || 0)) / 100
      color: root.fill
    }
  }

  Text {
    width: parent.width
    visible: text !== ""
    wrapMode: Text.Wrap
    textFormat: Text.PlainText
    text: root.detail
    color: Qt.alpha(Commons.Color.popups.text, 0.7)
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }
}
