/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2026 Leonhard Kargl <leo.kargl@proton.me>
 */

[GtkTemplate (ui = "/io/github/leolost2605/paper/ui/note-list-item.ui")]
public class Paper.NoteListItem : Granite.Bin {
    private Object? _item;
    public Object? item {
        get { return _item; }
        set {
            _item = value;
            rebuild_menu ();
        }
    }

    [GtkChild]
    private unowned Menu context_menu;

    private void rebuild_menu () {
        context_menu.remove_all ();

        if (_item == null) {
            return;
        }

        var edit_section = new Menu ();
        edit_section.append (_("Rename"), "note-list.rename-note");
        edit_section.append (_("Delete"), "note-list.delete-note");
        context_menu.append_section (null, edit_section);

        var tree_list_row = (Gtk.TreeListRow) _item;
        var file = (FileBase) tree_list_row.item;

        if (file is Directory) {
            var detailed_add_bookmark_name = Action.print_detailed_name ("library.add-bookmark", file.uri);

            var directory_section = new Menu ();
            directory_section.append (_("Bookmark"), detailed_add_bookmark_name);
            context_menu.append_section (null, directory_section);
        }
    }
}
