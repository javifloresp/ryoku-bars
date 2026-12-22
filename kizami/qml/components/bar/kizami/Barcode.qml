import QtQuick
import Lithic

// A word as a Code 39 barcode: nine marks a letter, bars and gaps in turn.
Item {
    id: root
    property string word: ""
    readonly property var codes: ({ A: 0x109, B: 0x049, C: 0x148, D: 0x019, E: 0x118, F: 0x058, G: 0x00d, H: 0x10c, I: 0x04c, J: 0x01c,
        K: 0x103, L: 0x043, M: 0x142, N: 0x013, O: 0x112, P: 0x052, Q: 0x007, R: 0x106, S: 0x046, T: 0x016, U: 0x181, V: 0x0c1,
        W: 0x1c0, X: 0x091, Y: 0x190, Z: 0x0d0, "*": 0x094 })
    readonly property var bars: {
        const out = [];
        let x = 0;
        for (const letter of "*" + root.word + "*") {
            for (let i = 0; i < 9; ++i) {
                const w = root.codes[letter] >> (8 - i) & 1 ? 2.5 : 1;
                if (i % 2 === 0)
                    out.push({ x: x, w: w });
                x += w;
            }
            x += 1;
        }
        return out;
    }
    implicitWidth: bars.length ? bars[bars.length - 1].x + bars[bars.length - 1].w : 0
    implicitHeight: 9
    Repeater {
        model: root.bars
        Rectangle {
            required property var modelData
            x: modelData.x
            width: modelData.w
            height: root.height
            color: Lithic.fg3
        }
    }
}
