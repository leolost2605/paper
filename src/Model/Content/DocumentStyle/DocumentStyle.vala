/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2026 Leonhard Kargl <leo.kargl@proton.me>
 */

/**
 * Encapsulates everything about a note that doesn't have to do with
 * the actual content. E.g. page layout, background patterns, and view modes.
 */
public class Paper.DocumentStyle : Object {
    /**
     * One of the components of the document style has changed.
     */
    public signal void changed ();

    public Database database { get; construct; }

    public ViewMode view_mode { get; private set; }
    public Background background { get; private set; }
    public PatternManager pattern { get; private set; }
    public PageFormat page_format { get; private set; }
    public OriginIndicator origin_indicator { get; private set; }

    public DocumentStyle (Database database) {
        Object (database: database);
    }

    construct {
        view_mode = new InfiniteViewMode ();
        background = new WhiteBackground ();

        pattern = new PatternManager (database);
        pattern.notify.connect (emit_changed);

        page_format = new PageFormat ();
        page_format.notify.connect (emit_changed);

        origin_indicator = new OriginIndicator (database);
        origin_indicator.notify.connect (emit_changed);
    }

    private void emit_changed () {
        changed ();
    }

    public Gee.Collection<Tilable> get_tilables () {
        var collection = new Gee.ArrayList<Tilable> ();

        if (pattern.active) {
            collection.add (pattern.get_tilable ());
        }

        return collection;
    }
}
