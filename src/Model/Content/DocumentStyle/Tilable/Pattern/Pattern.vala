/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2026 Leonhard Kargl <leo.kargl@proton.me>
 */

public class Paper.Pattern : Tilable {
    private const int LINES_PER_TILE = 10;

    public float width { get; construct; }
    public float height { get; construct; }
    public Gdk.RGBA color { get; construct; }
    public PatternStyle style { get; construct; }

    public Pattern (float width, float height, Gdk.RGBA color, PatternStyle style) {
        Object (width: width, height: height, color: color, style: style);
    }

    public override Graphene.Size get_tile_size () {
        return { width * LINES_PER_TILE, height * LINES_PER_TILE };
    }

    public override void snapshot_tile (Gtk.Snapshot snapshot) {
        style.snapshot (width, height, color, snapshot, LINES_PER_TILE);
    }
}
