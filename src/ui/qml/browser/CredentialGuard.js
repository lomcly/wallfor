(function install(token) {
    let allowed = null
    let pending = null
    let requestId = 0

    function kind(field) {
        if (!(field instanceof HTMLInputElement) || field.disabled || field.readOnly)
            return ""
        if (field.type === "password") return "пароля"
        if (!["text", "email", "tel"].includes(field.type)) return ""
        if (field.autocomplete.toLowerCase().split(/\s+/).includes("username")) return "логина"
        if (/^(username|user_name|userid|user_id|login|login_id|loginname|login_name)$/i.test(field.name)
            || /^(username|login)$/i.test(field.id)) return "логина"
        if (field.form && (field.type === "email" || field.type === "text")
            && field.form.querySelector('input[type="password"]')) return "логина"
        return ""
    }

    function request(field, type) {
        if (allowed === field || (pending && pending.field === field)) return
        pending = {field, id: ++requestId}
        console.info(token + JSON.stringify({id: requestId, type, origin: location.origin}))
    }

    window.__wallforCredentialDecision = function (id, accept) {
        if (!pending || pending.id !== id) return
        const field = pending.field
        pending = null
        if (!field.isConnected || document.activeElement !== field) return
        if (accept) allowed = field
        else field.blur()
    }

    window.addEventListener("focusin", event => {
        if (!event.isTrusted) return
        const field = event.composedPath()[0]
        const type = kind(field)
        if (type) request(field, type)
    }, true)

    window.addEventListener("focusout", event => {
        const field = event.composedPath()[0]
        if (allowed === field) allowed = null
        if (pending && pending.field === field) pending = null
    }, true)

    function guard(event) {
        if (!event.isTrusted) return
        const field = event.composedPath()[0]
        const type = kind(field)
        if (!type || allowed === field) return
        if (event.type === "keydown" && ["Tab", "Escape", "Shift", "Control", "Alt", "Meta"].includes(event.key)) return
        event.preventDefault()
        event.stopImmediatePropagation()
        request(field, type)
    }
    for (const name of ["keydown", "beforeinput", "paste", "drop", "compositionstart"])
        window.addEventListener(name, guard, true)
})("$WALLFOR_TOKEN");
