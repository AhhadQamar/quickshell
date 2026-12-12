pragma Singleton
import QtQuick
import Quickshell

// The colour a black body of a given temperature gives (Tanner Helland's approximation). It
// only draws the night light's scale and tints its readout; hyprsunset does the real work.
// A colour from here is the one place a raw colour is right: it shows what the screen will take.

Singleton {
    // [r, g, b], 0..255
    function rgb(k: real): var {
        const t = k / 100;
        let r, g, b;
        if (t <= 66) {
            r = 255;
            g = 99.4708025861 * Math.log(t) - 161.1195681661;
            b = t <= 19 ? 0 : 138.5177312231 * Math.log(t - 10) - 305.0447927307;
        } else {
            r = 329.698727446 * Math.pow(t - 60, -0.1332047592);
            g = 288.1221695283 * Math.pow(t - 60, -0.0755148492);
            b = 255;
        }
        const c = v => Math.max(0, Math.min(255, Math.round(v)));
        return [c(r), c(g), c(b)];
    }

    function at(k: real): color {
        const c = rgb(k);
        return Qt.rgba(c[0] / 255, c[1] / 255, c[2] / 255, 1);
    }
}
