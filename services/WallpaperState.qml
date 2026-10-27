pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "lib/wallpaper.js" as W

// What the user has marked in the wallpaper picker, kept in the state
// folder: favourites per profile and a fit per wallpaper. Both files are
// read once at start; a missing or malformed file counts as empty.
Singleton {
    id: root

    // { profileName: [path…] }
    property var favourites: ({})
    // { path: fit }
    property var fits: ({})
    // Where each remote wallpaper ended up: { "profile|url": path }. Names
    // aren't unique across a repo, so the URL is what identifies one.
    property var remoteFiles: ({})

    // The local file of a remote wallpaper in a profile, "" if none yet.
    function remoteFile(profile: string, url: string): string {
        return remoteFiles[profile + "|" + url] ?? "";
    }

    function setRemoteFile(profile: string, url: string, path: string) {
        const next = Object.assign({}, remoteFiles);
        next[profile + "|" + url] = path;
        remoteFiles = next;
        remoteView.setText(JSON.stringify(next, null, 4) + "\n");
    }

    // A profile was renamed: its favourites and remote files go with it.
    function renameProfile(oldName: string, newName: string) {
        const r = W.renameKeys(favourites, remoteFiles, oldName, newName);
        favourites = r.favourites;
        remoteFiles = r.remoteFiles;
        favFile.setText(JSON.stringify(favourites, null, 4) + "\n");
        remoteView.setText(JSON.stringify(remoteFiles, null, 4) + "\n");
    }

    function isFavourite(profile: string, path: string): bool {
        const list = favourites[profile];
        return Array.isArray(list) && list.indexOf(path) >= 0;
    }

    function toggleFavourite(profile: string, path: string) {
        const next = Object.assign({}, favourites);
        const list = Array.isArray(next[profile]) ? next[profile].slice() : [];
        const i = list.indexOf(path);
        if (i >= 0)
            list.splice(i, 1);
        else
            list.push(path);
        next[profile] = list;
        favourites = next;
        favFile.setText(JSON.stringify(next, null, 4) + "\n");
    }

    // The saved fit, else the default one.
    function fitOf(path: string): string {
        const f = fits[path];
        return W.FITS.indexOf(f) >= 0 ? f : WallpaperSettings.s.defaultFit;
    }

    function setFit(path: string, fit: string) {
        if (W.FITS.indexOf(fit) < 0)
            return;
        const next = Object.assign({}, fits);
        next[path] = fit;
        fits = next;
        fitFile.setText(JSON.stringify(next, null, 4) + "\n");
    }

    // An object whose values pass `keep`, else empty.
    function parse(text: string, keep: var): var {
        try {
            const v = JSON.parse(text);
            if (!v || typeof v !== "object" || Array.isArray(v))
                return ({});
            const out = ({});
            for (const k in v) {
                if (keep(v[k]))
                    out[k] = v[k];
            }
            return out;
        } catch (e) {
            return ({});
        }
    }

    // Read before anything can change them, so a save never overwrites
    // what hasn't been loaded yet.
    FileView {
        id: favFile
        path: Paths.stateDir + "/wallpaper-favourites.json"
        blockLoading: true
        printErrors: false
    }

    FileView {
        id: remoteView
        path: Paths.stateDir + "/wallpaper-remote.json"
        blockLoading: true
        printErrors: false
    }

    FileView {
        id: fitFile
        path: Paths.stateDir + "/wallpaper-fits.json"
        blockLoading: true
        printErrors: false
    }

    Component.onCompleted: {
        favourites = parse(favFile.text(), v => Array.isArray(v) && v.every(p => typeof p === "string"));
        fits = parse(fitFile.text(), v => W.FITS.indexOf(v) >= 0);
        remoteFiles = parse(remoteView.text(), v => typeof v === "string");
    }
}
