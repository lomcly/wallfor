.pragma library

var presets = [
    {id: "linux", label: "Linux · x86-64", platform: "Linux", uaPlatform: "X11; Linux x86_64", platformVersion: ""},
    {id: "windows", label: "Windows · x64", platform: "Windows", uaPlatform: "Windows NT 10.0; Win64; x64", platformVersion: "10.0.0"},
    {id: "mac", label: "macOS · Intel", platform: "macOS", uaPlatform: "Macintosh; Intel Mac OS X 10_15_7", platformVersion: "10.15.7"}
]

function preset(id) {
    return presets.find(item => item.id === id) || null
}

function generate(id, systemAgent, language) {
    const chosen = preset(id)
    const chromium = /\bChrome\/([0-9]+)/.exec(systemAgent)
    if (!chosen || !chromium) return null
    return {
        fingerprintPreset: chosen.id,
        userAgent: "Mozilla/5.0 (" + chosen.uaPlatform + ") AppleWebKit/537.36 (KHTML, like Gecko) Chrome/"
                   + chromium[1] + ".0.0.0 Safari/537.36",
        acceptLanguage: language,
        platformHint: chosen.platform,
        mobileHint: false
    }
}
