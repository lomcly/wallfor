(function() {
    'use strict';
    if (window.__wallforShieldInstalled) return;
    window.__wallforShieldInstalled = true;

    // Deterministic farbling seed per origin
    let originHash = 0;
    try {
        const host = (window.location && window.location.hostname) ? window.location.hostname : 'wallfor';
        for (let i = 0; i < host.length; i++) {
            originHash = ((originHash << 5) - originHash) + host.charCodeAt(i);
            originHash |= 0;
        }
    } catch (e) {}
    const bitFlip = Math.abs(originHash % 2) + 1; // 1 or 2

    // 1. Automation flags suppression
    try {
        Object.defineProperty(navigator, 'webdriver', { get: () => undefined, configurable: true });
        delete window.cdc_adoQpoasnfa76pfcZLmcfl_Array;
        delete window.cdc_adoQpoasnfa76pfcZLmcfl_Promise;
        delete window.cdc_adoQpoasnfa76pfcZLmcfl_Symbol;
    } catch (e) {}

    // 2. Hardware and device standardisation
    try {
        Object.defineProperty(navigator, 'hardwareConcurrency', { get: () => 4, configurable: true });
        Object.defineProperty(navigator, 'deviceMemory', { get: () => 8, configurable: true });
        Object.defineProperty(navigator, 'maxTouchPoints', { get: () => 0, configurable: true });
    } catch (e) {}

    // 3. Timezone alignment (UTC standard)
    try {
        Date.prototype.getTimezoneOffset = function() { return 0; };
        const origResolved = Intl.DateTimeFormat.prototype.resolvedOptions;
        Intl.DateTimeFormat.prototype.resolvedOptions = function() {
            const res = origResolved.apply(this, arguments);
            res.timeZone = 'UTC';
            return res;
        };
    } catch (e) {}

    // 4. Deterministic Canvas Farbling (per-origin consistency)
    try {
        const origToDataURL = HTMLCanvasElement.prototype.toDataURL;
        HTMLCanvasElement.prototype.toDataURL = function() {
            const dataUrl = origToDataURL.apply(this, arguments);
            if (typeof dataUrl === 'string' && dataUrl.startsWith('data:image/png')) {
                // Apply subtle deterministic shift to the last 2 characters of the signature
                const len = dataUrl.length;
                if (len > 30) {
                    const charCode = dataUrl.charCodeAt(len - 4);
                    const shifted = String.fromCharCode(charCode ^ bitFlip);
                    return dataUrl.slice(0, len - 4) + shifted + dataUrl.slice(len - 3);
                }
            }
            return dataUrl;
        };

        // Font metric farbling
        const origMeasureText = CanvasRenderingContext2D.prototype.measureText;
        CanvasRenderingContext2D.prototype.measureText = function(text) {
            const metrics = origMeasureText.apply(this, arguments);
            const delta = (bitFlip === 1 ? 0.00001 : -0.00001);
            try {
                Object.defineProperty(metrics, 'width', {
                    value: metrics.width + delta,
                    configurable: true
                });
            } catch (err) {}
            return metrics;
        };
    } catch (e) {}

    // 5. WebGL unmasked vendor/renderer standardisation
    try {
        const handleParam = function(origFn, gl, param) {
            if (param === 37445) return 'Google Inc. (Intel)';
            if (param === 37446) return 'ANGLE (Intel, Mesa Intel(R) UHD Graphics, OpenGL 4.6)';
            return origFn.call(gl, param);
        };
        if (window.WebGLRenderingContext) {
            const origGetParam1 = WebGLRenderingContext.prototype.getParameter;
            WebGLRenderingContext.prototype.getParameter = function(param) {
                return handleParam(origGetParam1, this, param);
            };
        }
        if (window.WebGL2RenderingContext) {
            const origGetParam2 = WebGL2RenderingContext.prototype.getParameter;
            WebGL2RenderingContext.prototype.getParameter = function(param) {
                return handleParam(origGetParam2, this, param);
            };
        }
    } catch (e) {}

    // 6. AudioContext fingerprint defense (seeded frequency noise)
    try {
        if (window.AnalyserNode) {
            const origGetFloat = AnalyserNode.prototype.getFloatFrequencyData;
            AnalyserNode.prototype.getFloatFrequencyData = function(array) {
                origGetFloat.apply(this, arguments);
                const noise = (bitFlip === 1 ? 0.00001 : -0.00001);
                for (let i = 0; i < array.length; i += 50) {
                    array[i] += noise;
                }
            };
        }
    } catch (e) {}
})();
