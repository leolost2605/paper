/*
* SPDX-License-Identifier: GPL-3.0-or-later
* SPDX-FileCopyrightText: 2026 Leonhard Kargl <leo.kargl@proton.me>
*/

/**
 * This is the facade of the note model.
 */
public class Paper.Content : Object {
    public signal void changed ();

    public Database database { get; construct; }

    public string id { get; private set; }

    public ViewMode view_mode { get; private set; }
    public Background background { get; private set; }
    public Pattern pattern { get; private set; }
    public PageFormat page_format { get; private set; }
    public OriginIndicator origin_indicator { get; private set; }

    public Selection selection { get; private set; }
    public UndoStack undo_stack { get; private set; }

    private ItemStore items;

    public Content (Database database) {
        Object (database: database);
    }

    construct {
        id = database.path;

        view_mode = new InfiniteViewMode ();
        background = new WhiteBackground ();

        pattern = new Pattern (database);
        pattern.notify.connect (emit_changed);

        page_format = new PageFormat ();
        page_format.notify.connect (emit_changed);

        origin_indicator = new OriginIndicator (database);
        origin_indicator.notify.connect (emit_changed);

        items = new ItemStore (database);
        selection = new Selection (items);
        undo_stack = new UndoStack (items);
    }

    private void emit_changed () {
        changed ();
    }

    public Gee.Collection<Item> get_items_intersecting_rect (Graphene.Rect rect) {
        return items.get_intersecting_rect (rect);
    }

    public void add_item (Item item) {
        items.add (item);
        undo_stack.notify_item_added (item);
        emit_changed ();
    }

    public void remove_item (Item item) {
        items.remove (item);
        undo_stack.notify_item_removed (item);
        emit_changed ();
    }

    public Gee.List<Page> calculate_pages () {
        var all_items = items.get_all ();
        var full_bounds = Item.compute_bounds (all_items);
        return page_format.calculate_pages (full_bounds);
    }

    public void select_items (Gee.Collection<Item> to_select) {
        selection.select (to_select);
        emit_changed ();
    }

    public void transform_selection (Gsk.Transform transform) {
        selection.transform (transform);
        emit_changed ();
    }

    public void commit_selection () {
        Gee.Collection<Item> removed_items, added_items;
        selection.commit (out removed_items, out added_items);
        undo_stack.notify_selection_committed (removed_items, added_items);
        emit_changed ();
    }

    public void delete_selection () {
        Gee.Collection<Item> removed_items;
        selection.delete (out removed_items);
        undo_stack.notify_selection_committed (removed_items, new Gee.ArrayList<Item> ());
        emit_changed ();
    }

    /**
     * This will also clear the selection by committing it.
     */
    public Gee.Collection<Item>? copy_selection () {
        var items = selection.copy_items ();
        commit_selection ();
        return items;
    }

    public void insert_items (Gee.Collection<Item> items_to_insert) {
        foreach (var item in items_to_insert) {
            items.add (item);
        }

        undo_stack.notify_selection_committed (new Gee.ArrayList<Item> (), items_to_insert);

        emit_changed ();
    }
}
