(async function (origin, token) {
    if (location.origin !== origin) {
        console.info(token + "failed")
        return
    }

    async function clearDatabases() {
        if (!globalThis.indexedDB) return
        if (!indexedDB.databases) throw new Error("IndexedDB enumeration unavailable")
        const databases = await indexedDB.databases()
        await Promise.all(databases.map(database => new Promise((resolve, reject) => {
            const request = indexedDB.deleteDatabase(database.name)
            request.onsuccess = resolve
            request.onerror = reject
            request.onblocked = reject
        })))
    }

    const tasks = [
        () => localStorage.clear(),
        () => sessionStorage.clear(),
        clearDatabases,
        async () => {
            if (globalThis.caches) await Promise.all((await caches.keys()).map(key => caches.delete(key)))
        },
        async () => {
            if (navigator.serviceWorker)
                await Promise.all((await navigator.serviceWorker.getRegistrations()).map(worker => worker.unregister()))
        },
        async () => {
            if (!navigator.storage?.getDirectory) return
            const directory = await navigator.storage.getDirectory()
            for await (const name of directory.keys()) await directory.removeEntry(name, {recursive: true})
        }
    ]
    const results = await Promise.allSettled(tasks.map(task => Promise.resolve().then(task)))
    console.info(token + (results.every(item => item.status === "fulfilled") ? "done" : "partial"))
})
