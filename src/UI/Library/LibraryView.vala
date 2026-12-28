/*
* SPDX-License-Identifier: GPL-3.0-or-later
* SPDX-FileCopyrightText: 2026 Leonhard Kargl <leo.kargl@proton.me>
*/

[GtkTemplate (ui = "/io/github/leolost2605/paper/ui/library-view.ui")]
public class Paper.LibraryView : Adw.NavigationPage {
    [GtkChild]
    private unowned ListStore sidebar_sections;

    private Home home;
    private BookmarksManager bookmarks;

    construct {
        home = new Home ();
        bookmarks = new BookmarksManager ();

        var special_section = new ListStore (typeof (FileList));
        special_section.append (new FileList (_("Home"), home.files, home.uri, "user-home"));
        special_section.append (new FileList (_("Recents"), new ListStore (typeof (FileBase)), null, "document-open-recent"));

        var bookmarks_section = new Gtk.MapListModel (bookmarks.directories, bookmark_to_file_list);

        sidebar_sections.append (special_section);
        sidebar_sections.append (bookmarks_section);

        var add_bookmark_action = new SimpleAction ("add-bookmark", VariantType.STRING);
        add_bookmark_action.activate.connect (add_bookmark);
        var remove_bookmark_action = new SimpleAction ("remove-bookmark", VariantType.STRING);
        remove_bookmark_action.activate.connect (remove_bookmark);

        var action_group = new SimpleActionGroup ();
        action_group.add_action (add_bookmark_action);
        action_group.add_action (remove_bookmark_action);
        insert_action_group ("library", action_group);
    }

    private static Object bookmark_to_file_list (owned Object obj) {
        var dir = (Directory) obj;
        dir.load ();

        var file_list = new FileList (dir.display_name, dir.children, dir.uri, "folder") {
            is_special = false
        };
        return file_list;
    }

    private void add_bookmark (Variant? param) {
        var uri = param.get_string ();
        bookmarks.add_directory.begin (uri);
    }

    private void remove_bookmark (Variant? param) {
        var uri = param.get_string ();
        bookmarks.remove_directory (uri);
    }
}
