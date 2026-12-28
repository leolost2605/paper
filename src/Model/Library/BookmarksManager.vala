/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2026 Leonhard Kargl <leo.kargl@proton.me>
 */

public class Paper.BookmarksManager : Object {
    private static Settings settings = new Settings ("io.github.leolost2605.paper");

    private ListStore _directories;
    public ListModel directories { get { return _directories; } }

    construct {
        _directories = new ListStore (typeof (Directory));

        load.begin ();

        _directories.items_changed.connect (update_settings);
    }

    private async void load () {
        var uris = settings.get_strv ("bookmarks");

        foreach (var uri in uris) {
            var dir = yield FileBase.get_for_uri (uri);

            if (dir == null) {
                continue;
            }

            _directories.append (dir);
        }
    }

    private void update_settings () {
        var uris = new string[_directories.n_items];
        for (uint i = 0; i < _directories.n_items; i++) {
            var dir = (Directory) _directories.get_item (i);
            uris[i] = dir.uri;
        }
        settings.set_strv ("bookmarks", uris);
    }

    public async void add_directory (string uri) {
        var dir = yield FileBase.get_for_uri (uri);

        if (!(dir is Directory)) {
            warning ("Tried to add non-directory to bookmarks: %s", uri);
            return;
        }

        _directories.append ((Directory) dir);
    }

    public void remove_directory (string uri) {
        uint index;
        if (!find_directory (uri, out index)) {
            warning ("Tried to remove non-existent directory from bookmarks: %s", uri);
            return;
        }

        _directories.remove (index);
    }

    private bool find_directory (string uri, out uint index) {
        for (uint i = 0; i < _directories.get_n_items (); i++) {
            var dir = (Directory) _directories.get_item (i);
            if (dir.uri == uri) {
                index = i;
                return true;
            }
        }
        index = Gtk.INVALID_LIST_POSITION;
        return false;
    }
}
