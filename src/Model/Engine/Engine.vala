/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2026 Leonhard Kargl <leo.kargl@proton.me>
 */

/**
 * All UI interaction goes via the engine. UI doesn't interact
 * with the content directly.
 */
public class Paper.Engine : Object, Gdk.Paintable {
    public bool can_undo { get { return content != null ? content.undo_stack.can_undo : false; } }
    public bool can_redo { get { return content != null ? content.undo_stack.can_redo : false; } }
    public bool has_selection { get { return content != null ? !content.selection.is_empty : false; } }

    private Renderer renderer;
    private Viewport viewport;

    private Content? content;
    private Tool? tool;

    private Graphene.Size last_snapshot_size = { 0, 0 };
    private RenderFlags next_render_flags = NONE;

    construct {
        renderer = new Renderer ();
        viewport = new Viewport ();
    }

    public void load_content (Content content) {
        if (tool != null && this.content != null) {
            tool.deactivate (this.content);
        }

        if (this.content != null) {
            content.undo_stack.notify.disconnect (on_undo_stack_notify);
            content.selection.notify.disconnect (on_selection_notify);
            content.document_style.changed.disconnect (on_style_changed);
        }

        this.content = content;

        if (this.content != null) {
            content.undo_stack.notify.connect (on_undo_stack_notify);
            content.selection.notify.connect (on_selection_notify);
            content.document_style.changed.connect (on_style_changed);
        }

        if (tool != null && this.content != null) {
            tool.activate (this.content);
        }

        viewport.load_and_set_state_id (content.id, last_snapshot_size);

        notify_property ("can-undo");
        notify_property ("can-redo");
        notify_property ("has-selection");

        maybe_queue_render (TOOL_CHANGED | ZOOM_CHANGED | TRANSLATION_CHANGED | STROKES_CHANGED);
    }

    private void on_undo_stack_notify (ParamSpec pspec) {
        notify_property (pspec.name);
    }

    private void on_selection_notify () {
        notify_property ("has-selection");
    }

    private void on_style_changed () {
        maybe_queue_render (STYLE_CHANGED);
    }

    public void load_tool (Tool? tool) {
        RenderFlags flags = NONE;

        if (this.tool != null && content != null) {
            this.tool.deactivate (content);

            flags |= TOOL_CHANGED;
        }

        this.tool = tool;

        if (this.tool != null && content != null) {
            this.tool.activate (content);

            flags |= TOOL_CHANGED;
        }

        maybe_queue_render (flags);
    }

    public void snapshot (Gdk.Snapshot snapshot, double width, double height) {
        last_snapshot_size.width = (float) width;
        last_snapshot_size.height = (float) height;

        var bounds = Graphene.Rect () {
            size = last_snapshot_size
        };

        renderer.snapshot (content, viewport, (Gtk.Snapshot) snapshot, bounds, next_render_flags);

        if (tool != null) {
            renderer.snapshot_tool (tool, viewport, (Gtk.Snapshot) snapshot, next_render_flags);
        }

        next_render_flags = NONE;
    }

    private void maybe_queue_render (RenderFlags flags) {
        if (flags == NONE) {
            return;
        }

        next_render_flags |= flags;

        if (next_render_flags != NONE) {
            invalidate_contents ();
        }
    }

    public void move_view (float dx, float dy) {
        viewport.move_by_widget_coords (dx, dy);

        maybe_queue_render (TRANSLATION_CHANGED);
    }

    public void zoom_view (float scale, Graphene.Point center) {
        viewport.zoom_with_center (scale, center);

        maybe_queue_render (ZOOM_CHANGED);
    }

    public void go_to_origin () {
        viewport.go_to_origin (last_snapshot_size);

        maybe_queue_render (TRANSLATION_CHANGED | ZOOM_CHANGED);
    }

    public void start_event (Graphene.Point point) {
        if (tool == null || content == null) {
            return;
        }

        var transformed = viewport.widget_to_content_coords (point);
        var flags = tool.start (content, transformed.x, transformed.y);

        maybe_queue_render (flags);
    }

    public void motion_event (Graphene.Point point, Graphene.Point[] backlog) {
        if (tool == null || content == null) {
            return;
        }

        var transformed = viewport.widget_to_content_coords (point);
        var transformed_backlog = new Graphene.Point[backlog.length];

        for (int i = 0; i < backlog.length; i++) {
            transformed_backlog[i] = viewport.widget_to_content_coords (backlog[i]);
        }

        var flags = tool.motion (content, transformed.x, transformed.y, transformed_backlog);

        maybe_queue_render (flags);
    }

    public void commit_event (Graphene.Point point) {
        if (tool == null || content == null) {
            return;
        }

        var transformed = viewport.widget_to_content_coords (point);
        var flags = tool.commit (content, transformed.x, transformed.y);

        maybe_queue_render (flags);
    }

    public void undo () {
        content.undo_stack.undo ();

        maybe_queue_render (STROKES_CHANGED);
    }

    public void redo () {
        content.undo_stack.redo ();

        maybe_queue_render (STROKES_CHANGED);
    }

    public void delete_selection () {
        content.delete_selection ();

        maybe_queue_render (STROKES_CHANGED | TOOL_CHANGED);
    }

    public Value? copy_selection () {
        var items = content.copy_selection ();

        if (items == null) {
            return null;
        }

        /* The selection has been committed and cleared */
        maybe_queue_render (STROKES_CHANGED | TOOL_CHANGED);

        return items;
    }

    public void paste (Graphene.Point point, Value value) {
        var transformed_point = viewport.widget_to_content_coords (point);

        var transform = new Gsk.Transform ().translate (transformed_point);

        var items = (Gee.Collection<Item>) value;
        var bounds = Item.compute_bounds (items);
        var center = bounds.get_center ();

        transform = transform.translate ({ -center.x, -center.y });

        var items_to_insert = new Gee.ArrayList<Item> ();
        foreach (var item in items) {
            var transformed_item = item.copy_transformed (transform);
            items_to_insert.add (transformed_item);
        }

        content.insert_items (items_to_insert);

        maybe_queue_render (STROKES_CHANGED | TOOL_CHANGED);
    }

    public async void export_pdf (File target_file) throws Error {
        var exporter = new PdfExporter (renderer, content);
        yield exporter.export (target_file);
    }

    public async void import_pdf (File file) throws Error {
        var document = new Poppler.Document.from_gfile (file, null, null);

        float y = 0;
        for (int i = 0; i < document.get_n_pages (); i++) {
            content.add_item (new PdfPage (file, i, { 0, y }));

            double page_height;
            document.get_page (i).get_size (null, out page_height);
            y += (float) page_height + 20;
        }
    }

    public static Type get_clipboard_type () {
        return typeof (Gee.Collection);
    }
}
