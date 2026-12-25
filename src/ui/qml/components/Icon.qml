import QtQuick
import "../styles"

Canvas {
    id: icon
    property string name: ""
    property color ink: Theme.secondary
    implicitWidth: 18
    implicitHeight: 18
    antialiasing: true
    smooth: true
    renderTarget: Canvas.FramebufferObject
    renderStrategy: Canvas.Immediate

    onInkChanged: requestPaint()
    onNameChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        const c = getContext("2d")
        c.reset()
        c.imageSmoothingEnabled = true
        c.imageSmoothingQuality = "high"
        c.scale(width / 24, height / 24)
        c.strokeStyle = ink
        c.fillStyle = ink
        c.lineWidth = 1.75
        c.lineCap = "round"
        c.lineJoin = "round"
        function line(points) {
            c.beginPath()
            c.moveTo(points[0], points[1])
            for (let i=2; i<points.length; i+=2) c.lineTo(points[i], points[i+1])
            c.stroke()
        }
        function circle(x, y, radius) {
            c.beginPath()
            c.arc(x, y, radius, 0, Math.PI*2)
            c.stroke()
        }
        function box(x, y, w, h) {
            c.beginPath()
            c.roundedRect(x, y, w, h, 2, 2)
            c.stroke()
        }
        switch (name) {
        case "shield":
            line([12,3,20,6,20,12,17,17,12,21,7,17,4,12,4,6,12,3])
            line([9,12,11,14,15,10])
            break
        case "network":
            line([5,12,12,5,19,12,12,19,5,12])
            circle(12,5,2); circle(19,12,2); circle(12,19,2); circle(5,12,2)
            break
        case "profile":
            circle(12,8,3.2)
            c.beginPath(); c.arc(12,18,6,Math.PI,0); c.stroke()
            break
        case "globe":
            circle(12,12,8)
            line([4,12,20,12])
            c.beginPath(); c.ellipse(12,12,3.7,8,0,0,Math.PI*2); c.stroke()
            break
        case "search":
            circle(10,10,5.4); line([14,14,20,20]); break
        case "more": circle(6,12,.7); circle(12,12,.7); circle(18,12,.7); break
        case "plus": line([12,5,12,19]); line([5,12,19,12]); break
        case "close": line([6,6,18,18]); line([18,6,6,18]); break
        case "left": line([14,6,8,12,14,18]); break
        case "right": line([10,6,16,12,10,18]); break
        case "down": line([6,9,12,15,18,9]); break
        case "arrow": line([4,12,20,12,14,6]); line([20,12,14,18]); break
        case "external": box(4,8,12,12); line([11,13,20,4,15,4]); line([20,4,20,9]); break
        case "reload":
            c.beginPath(); c.arc(12,12,7,0.12,5.5); c.stroke()
            line([19,4,19,9,14,9]); break
        case "sidebar": box(3,5,18,14); line([9,5,9,19]); break
        case "split": box(3,5,18,14); line([12,5,12,19]); break
        case "space": box(4,4,7,7); box(13,4,7,7); box(4,13,7,7); box(13,13,7,7); break
        case "tabs":
            line([5,17,5,8,11,8,13,10,20,10,20,17,5,17]); line([8,5,14,5,16,7,20,7]); break
        case "tabsLeft":
            line([7,5,7,19]); line([11,6,19,6]); line([11,12,17,12]); line([11,18,19,18]); break
        case "tabsTop":
            line([4,11,20,11]); line([5,7,9,7]); line([12,7,19,7]); line([7,16,17,16]); break
        case "newTab":
            box(4,5,16,14); line([9,12,15,12]); line([12,9,12,15]); break
        case "findTab":
            line([4,18,4,6,15,6,15,9]); circle(14,13,4); line([17,16,21,20]); break
        case "sections":
            line([9,6,20,6]); line([9,12,20,12]); line([9,18,20,18]); circle(4,6,.5); circle(4,12,.5); circle(4,18,.5); break
        case "windows":
            line([8,5,20,5,20,15]); box(4,9,12,10); break
        case "tab": box(4,4,16,16); line([4,9,20,9]); break
        case "download": line([12,4,12,15,8,11]); line([12,15,16,11]); line([4,16,4,20,20,20,20,16]); break
        case "history": circle(12,12,7); line([12,7,12,12,15,14]); break
        case "settings":
            circle(12,12,4); circle(12,12,8)
            for (let i=0; i<8; ++i) {
                const a=i*Math.PI/4
                line([12+8*Math.cos(a),12+8*Math.sin(a),12+10*Math.cos(a),12+10*Math.sin(a)])
            }
            break
        case "lock": box(6,10,12,10); c.beginPath(); c.arc(12,10,4,Math.PI,0); c.stroke(); break
        case "warning": line([12,3,22,20,2,20,12,3]); line([12,9,12,14]); circle(12,17,0.3); break
        case "activity": line([3,12,7,12,10,5,14,19,17,12,21,12]); break
        case "tor":
            line([12,3,16,8,20,12,20,16,16,20,8,20,4,16,4,12,8,8,12,3])
            line([12,8,16,13,16,16,12,20,8,16,8,13,12,8])
            break
        case "check": line([5,12,10,17,19,7]); break
        case "terminal": box(3,5,18,14); line([7,9,10,12,7,15]); line([13,15,17,15]); break
        case "fingerprint":
            c.beginPath(); c.arc(12,12,8,Math.PI,Math.PI*2.15); c.stroke()
            c.beginPath(); c.arc(12,12,5,Math.PI,Math.PI*2.30); c.stroke()
            c.beginPath(); c.arc(12,12,2,Math.PI,Math.PI*2.55); c.stroke()
            line([4,12,4,16]); line([7,12,7,18]); line([10,12,10,20]); line([12,15,12,21])
            break
        case "audio":
            line([5,9,9,9,13,5,13,19,9,15,5,15,5,9])
            c.beginPath(); c.arc(13,12,4,-Math.PI/3,Math.PI/3); c.stroke()
            c.beginPath(); c.arc(13,12,7,-Math.PI/3,Math.PI/3); c.stroke()
            break
        case "audioMuted":
            line([5,9,9,9,13,5,13,19,9,15,5,15,5,9])
            line([16,9,20,15]); line([20,9,16,15])
            break
        case "bookmark":
            line([6,4,18,4,18,20,12,16,6,20,6,4])
            break
        case "bookmarkFilled":
            c.beginPath(); c.moveTo(6,4); c.lineTo(18,4); c.lineTo(18,20); c.lineTo(12,16); c.lineTo(6,20); c.closePath(); c.fill()
            break
        case "star":
            line([12,2,15,8,21,9,17,14,18,21,12,17,6,21,7,14,3,9,9,8,12,2])
            break
        case "starFilled":
            c.beginPath()
            c.moveTo(12,2); c.lineTo(15,8); c.lineTo(21,9); c.lineTo(17,14); c.lineTo(18,21)
            c.lineTo(12,17); c.lineTo(6,21); c.lineTo(7,14); c.lineTo(3,9); c.lineTo(9,8)
            c.closePath(); c.fill()
            break
        case "copy":
            box(8,8,12,12)
            line([4,16,4,4,16,4])
            break
        case "zoom":
            circle(10,10,5.4); line([14,14,20,20])
            line([10,7,10,13]); line([7,10,13,10])
            break
        }
    }
}
