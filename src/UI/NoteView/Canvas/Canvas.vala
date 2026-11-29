/*
* SPDX-License-Identifier: GPL-3.0-or-later
* SPDX-FileCopyrightText: 2026 Leonhard Kargl <leo.kargl@proton.me>
*/

public class Paper.Canvas : Granite.Bin {
    public ToolSelection tool_selection { private get; construct; }
    public Engine engine { private get; construct; }

    private Menu menu;

    private InputHandler input_handler;
    private MoveHandler move_handler;

    public Canvas (ToolSelection tool_selection, Engine engine) {
        Object (tool_selection: tool_selection, engine: engine);
    }

    construct {
        var texture = Gdk.Texture.from_resource ("/io/github/leolost2605/paper/cursor-dot-small");
        var drawing_cursor = new Gdk.Cursor.from_texture (texture, 32, 32, null);

        var picture = new Gtk.Picture.for_paintable (engine) {
            cursor = drawing_cursor
        };

        menu = new Menu ();

        var popover = new Gtk.PopoverMenu.from_model (menu) {
            has_arrow = false,
            halign = START,
            valign = START
        };
        popover.show.connect (on_show_popover);

        var popover_bin = new Gtk.PopoverBin () {
            child = picture,
            handle_input = true,
            popover = popover,
        };

        child = popover_bin;

        input_handler = new InputHandler (popover_bin, tool_selection, engine);
        move_handler = new MoveHandler (popover_bin, engine);
    }

    private void on_show_popover (Gtk.Widget widget) {
        var popover = (Gtk.Popover) widget;
        var pointing_to = popover.pointing_to;
        var pointing_variant = new Variant ("(dd)", (double) pointing_to.x, (double) pointing_to.y);

        menu.remove_all ();
        menu.append (_("Paste"), Action.print_detailed_name ("drawing-area.paste", pointing_variant));
    }
}
