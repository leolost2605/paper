/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2026 Leonhard Kargl <leo.kargl@proton.me>
 */

public class Paper.PatternManager : Object {
    public Database database { private get; construct; }

    public bool active { get; set; default = false; }

    public float width { get; set; default = 20; }
    public float height { get; set; default = 20; }
    public Gdk.RGBA? color { get; set; default = Gdk.RGBA () { red = 0.26f, green = 0.68f, blue = 0.94f, alpha = 0.5f }; }

    public Gtk.SingleSelection style { get; private set; }

    private Tilable? current_tilable;

    public PatternManager (Database database) {
        Object (database: database);
    }

    construct {
        var style_store = new ListStore (typeof (PatternStyle));
        style_store.append (new GridStyle ());

        style = new Gtk.SingleSelection (style_store);

        database.ready.connect (load_from_database);
        notify.connect (save_to_database);
    }

    private void load_from_database () {
        try {
            if (!database.has_pattern ()) {
                return;
            }

            bool active;
            uint style;
            float width, height;
            Gdk.RGBA color;

            database.get_pattern (out active, out style, out width, out height, out color);

            this.active = active;
            this.style.selected = style;
            this.width = width;
            this.height = height;
            this.color = color;
        } catch (Error e) {
            warning ("Failed to load pattern from database: %s", e.message);
        }
    }

    private void save_to_database () {
        current_tilable = null;

        try {
            database.set_pattern (active, style.selected, width, height, color);
        } catch (Error e) {
            warning ("Failed to save pattern to database: %s", e.message);
        }
    }

    public Tilable get_tilable () {
        if (current_tilable == null) {
            current_tilable = new Pattern (width, height, color, (PatternStyle) style.selected_item);
        }

        return current_tilable;
    }
}
