/*
* SPDX-License-Identifier: GPL-3.0-or-later
* SPDX-FileCopyrightText: 2026 Leonhard Kargl <leo.kargl@proton.me>
*/

public class Paper.InputHandler : Object {
    public Gtk.Widget target { private get; construct; }
    public ToolSelection tool_selection { private get; construct; }
    public Engine engine { private get; construct; }

    private Gtk.GestureStylus stylus_gesture;

    private Gdk.DeviceTool? last_device_tool;

    public InputHandler (Gtk.Widget target, ToolSelection tool_selection, Engine engine) {
        Object (target: target, tool_selection: tool_selection, engine: engine);
    }

    construct {
        stylus_gesture = new Gtk.GestureStylus () {
            stylus_only = true
        };
        stylus_gesture.down.connect (on_down);
        stylus_gesture.motion.connect (on_motion);
        stylus_gesture.up.connect (on_up);
        stylus_gesture.proximity.connect (on_proximity);
        target.add_controller (stylus_gesture);

        var drag_gesture = new Gtk.GestureDrag () {
            exclusive = true // Mouse only
        };
        drag_gesture.drag_begin.connect (on_drag_begin);
        drag_gesture.drag_update.connect (on_drag_update);
        drag_gesture.drag_end.connect (on_drag_end);
        target.add_controller (drag_gesture);
    }

    private Graphene.Point get_point (double x, double y) {
        return Graphene.Point () {
            x = (float) x,
            y = (float) y
        };
    }

    private Graphene.Point[] get_history (Gdk.TimeCoord[] time_coords) {
        Graphene.Point[] points = {};
        foreach (var time_coord in time_coords) {
            if (!(Gdk.AxisFlags.X in time_coord.flags && Gdk.AxisFlags.Y in time_coord.flags)) {
                continue;
            }

            points += get_point (time_coord.axes[Gdk.AxisUse.X], time_coord.axes[Gdk.AxisUse.Y]);
        }

        return points;
    }

    private void on_down (double x, double y) {
        if (((Gdk.ButtonEvent) stylus_gesture.get_current_event ()).get_button () != 1) {
            /* With styluses button 1 means touching the screen. However due to a bug in gtk
               it will send up and down on any buttons press/release so also on other buttons like the
               side buttons on the pen. However motion is only sent for button 1 so this early return is not
               needed there */
            return;
        }

        stylus_gesture.set_state (CLAIMED);
        engine.start_event (get_point (x, y));
    }

    private void on_motion (double x, double y) {
        Gdk.TimeCoord[] time_coords;
        stylus_gesture.get_backlog (out time_coords);

        var points = get_history (time_coords);

        engine.motion_event (get_point (x, y), points);
    }

    private void on_up (double x, double y) {
        if (((Gdk.ButtonEvent) stylus_gesture.get_current_event ()).get_button () != 1) {
            /* See comment in on_down */
            return;
        }

        engine.commit_event (get_point (x, y));
    }

    private void on_proximity () {
        if (stylus_gesture.get_device_tool () == last_device_tool) {
            return;
        }

        last_device_tool = stylus_gesture.get_device_tool ();

        switch (last_device_tool.tool_type) {
            case PEN:
                tool_selection.select_last_tool_of_type (typeof (Pen));
                break;

            case ERASER:
                tool_selection.select_last_tool_of_type (typeof (Eraser));
                break;

            default:
                break;
        }
    }

    private void on_drag_begin (double start_x, double start_y) {
        engine.start_event (get_point (start_x, start_y));
    }

    private void on_drag_update (Gtk.GestureDrag drag, double offset_x, double offset_y) {
        double start_x, start_y;
        drag.get_start_point (out start_x, out start_y);

        var event = drag.get_current_event ();
        var event_history = event.get_history ();

        Graphene.Point[] history = {};
        if (event_history != null) {
            adjust_time_coords_for_surface_transform (ref event_history);
            history = get_history (event_history);
        }

        engine.motion_event (get_point (start_x + offset_x, start_y + offset_y), history);
    }

    private void adjust_time_coords_for_surface_transform (ref Gdk.TimeCoord[] coords) {
        var native = target.get_native ();

        double surface_x, surface_y;
        native.get_surface_transform (out surface_x, out surface_y);

        for (uint i = 0; i < coords.length; i++) {
            var coord = coords[i];

            Graphene.Point new_point;
            native.compute_point (
                target,
                { (float) (coord.axes[Gdk.AxisUse.X] - surface_x), (float) (coord.axes[Gdk.AxisUse.Y] - surface_y) },
                out new_point
            );

            coord.axes[Gdk.AxisUse.X] = new_point.x;
            coord.axes[Gdk.AxisUse.Y] = new_point.y;
            coords[i] = coord;
        }
    }

    private void on_drag_end (Gtk.GestureDrag drag, double offset_x, double offset_y) {
        double start_x, start_y;
        drag.get_start_point (out start_x, out start_y);

        engine.commit_event (get_point (start_x + offset_x, start_y + offset_y));
    }
}
