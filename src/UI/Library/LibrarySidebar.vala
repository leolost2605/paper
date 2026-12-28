/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2026 Leonhard Kargl <leo.kargl@proton.me>
 */

[GtkTemplate (ui = "/io/github/leolost2605/paper/ui/library-sidebar.ui")]
public class Paper.LibrarySidebar : Granite.Bin {
    public ListModel items { get; construct; }

    public uint selected { get; set; }
    public Object selected_item { get; set;}

    public Gtk.Expression name_expression { get; set; }
    public Gtk.Expression? icon_name_expression { get; set; }
    public Gtk.Expression? section_name_expression { get; set; }
    public Gtk.Expression? context_menu_expression { get; set; }

    [GtkCallback]
    private void on_setup (Object obj) {
        var item = (Gtk.ListItem) obj;
        item.child = new LibrarySidebarChild ();
    }

    [GtkCallback]
    private void on_bind (Object obj) {
        var item = (Gtk.ListItem) obj;
        var child = (LibrarySidebarChild) item.child;
        child.text = evaluate_string_expression (name_expression, item.item) ?? "Unknown Item";
        child.icon_name = evaluate_string_expression (icon_name_expression, item.item);
        child.context_menu = (MenuModel?) evaluate_object_expression (context_menu_expression, item.item);
    }

    [GtkCallback]
    private void on_header_setup (Object obj) {
        // Currently does nothing
    }

    [GtkCallback]
    private void on_header_bind (Object obj) {
        var header = (Gtk.ListHeader) obj;

        var section_name = evaluate_string_expression (section_name_expression, header.item);

        if (section_name != null) {
            var label = new Gtk.Label ("<b>" + section_name + "</b>") {
                halign = START,
                use_markup = true
            };
            header.child = label;
        } else {
            header.child = null;
        }
    }

    private string? evaluate_string_expression (Gtk.Expression? expression, Object? obj) {
        if (expression == null || expression.get_value_type () != typeof (string)) {
            return null;
        }

        Value val = {};
        if (!expression.evaluate (obj, ref val)) {
            return null;
        }

        return val.get_string ();
    }

    private Object? evaluate_object_expression (Gtk.Expression? expression, Object? obj) {
        if (expression == null) {
            return null;
        }

        Value val = {};
        if (!expression.evaluate (obj, ref val)) {
            return null;
        }

        return val.get_object ();
    }
}

[GtkTemplate (ui = "/io/github/leolost2605/paper/ui/library-sidebar-child.ui")]
private class Paper.LibrarySidebarChild : Granite.Bin {
    public string text { get; set; }
    public string? icon_name { get; set; }
    public MenuModel? context_menu { get; set; }

    [GtkCallback]
    private bool string_to_bool (string? str) {
        return str != null;
    }

    [GtkCallback]
    private bool object_to_bool (Object? obj) {
        return obj != null;
    }
}
