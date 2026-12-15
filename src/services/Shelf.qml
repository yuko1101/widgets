pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Shelf: things dropped on the shelf chip, held until removed or the shell restarts
//
// Items: { id, kind, uri, name, detail, text }
//   kind "file"  a local file (uri = file://…). Only a reference: the file itself stays where it is
//   kind "image" image data without a file (e.g. from some browsers), saved to the cache dir
//   kind "link"  a URL that is not a local file
//   kind "text"  plain text
Singleton {
    id: root

    property var items: []          // newest first
    property int nextId: 1
    readonly property string imageDir: Quickshell.cachePath("shelf")

    // ---- Adding ----

    // Adds what a DropArea received. Returns the number of items added
    function addDrop(drop): int {
        const added = [];
        if (drop.hasUrls) {
            for (const u of drop.urls) added.push(fromUrl(String(u)));
        } else if (drop.hasText && drop.text.trim()) {
            const t = drop.text;
            added.push(/^[a-z][a-z0-9+.-]*:\/\/\S+$/i.test(t.trim()) ? fromUrl(t.trim()) : textItem(t));
        } else {
            const format = ["image/png", "image/jpeg", "image/webp"].find(f => drop.formats.includes(f));
            if (format) added.push(imageItem(drop.getDataAsArrayBuffer(format), format.slice(6)));
        }
        for (const item of added.filter(i => i)) put(item);
        return added.length;
    }

    function fromUrl(url: string): var {
        if (url.startsWith("file://")) {
            const path = decodeURIComponent(url.slice(7));
            const parts = path.replace(/\/$/, "").split("/");
            const name = parts.pop() || "/";
            const dir = parts.join("/") || "/";
            const home = Quickshell.env("HOME");
            return { kind: "file", uri: url, name: name, text: path,
                     detail: home && (dir === home || dir.startsWith(home + "/")) ? "~" + dir.slice(home.length) : dir };
        }
        const m = url.match(/^[a-z][a-z0-9+.-]*:\/\/([^/?#]+)(.*)$/i);
        return { kind: "link", uri: url, name: m ? m[1] + (m[2].length > 1 ? m[2] : "") : url,
                 detail: m ? m[1] : "", text: url };
    }

    function textItem(text: string): var {
        const line = text.trim().split("\n")[0];
        const lines = text.trim().split("\n").length;
        return { kind: "text", uri: "", name: line, text: text,
                 detail: lines > 1 ? `${lines} lines` : `${text.length} characters` };
    }

    function imageItem(data, ext: string): var {
        const id = nextId;   // put() takes this id next
        const path = `${imageDir}/image-${id}.${ext}`;
        writer.path = path;
        writer.setData(data);
        return { kind: "image", uri: "file://" + path, name: `Image ${id}.${ext}`,
                 detail: `${Math.round(data.byteLength / 1024)} KB`, text: path };
    }

    // Dropping the same thing again moves it to the top instead of adding a copy
    function put(item) {
        const key = item.kind === "text" ? item.text : item.uri;
        const rest = items.filter(i => (i.kind === "text" ? i.text : i.uri) !== key);
        item.id = nextId++;
        items = [item].concat(rest);
    }

    // ---- Removing ----

    function remove(id: int) {
        const item = items.find(i => i.id === id);
        if (item?.kind === "image") deleteFile(item.text);
        items = items.filter(i => i.id !== id);
    }

    function clear() {
        for (const item of items) if (item.kind === "image") deleteFile(item.text);
        items = [];
    }

    function deleteFile(path: string) {
        Quickshell.execDetached(["rm", "-f", "--", path]);
    }

    // ---- Using ----

    // MIME data for dragging an item out
    function mimeData(item): var {
        if (item.kind === "text") return { "text/plain": item.text };
        return { "text/uri-list": item.uri + "\r\n", "text/plain": item.kind === "link" ? item.uri : item.text };
    }

    function copy(item) {
        Quickshell.clipboardText = item.text;
    }

    function open(item) {
        if (item.uri) Quickshell.execDetached(["xdg-open", item.uri]);
    }

    // Images saved by an earlier run are not listed anymore: start with an empty directory
    Process {
        running: true
        command: ["sh", "-c", 'rm -rf -- "$1" && mkdir -p -- "$1"', "sh", root.imageDir]
    }

    FileView {
        id: writer
        printErrors: false
        preload: false
    }
}
