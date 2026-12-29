/*
* SPDX-License-Identifier: GPL-3.0-or-later
* SPDX-FileCopyrightText: 2026 Leonhard Kargl <leo.kargl@proton.me>
*/

/**
 * This is the facade of the note model.
 */
public class Paper.Content : Object {
    public Database database { get; construct; }

    public string id { get; private set; }

    public DocumentStyle document_style { get; private set; }

    public Selection selection { get; private set; }
    public UndoStack undo_stack { get; private set; }

    private ItemStore items;

    public Content (Database database) {
        Object (database: database);
    }

    construct {
        id = database.path;

        document_style = new DocumentStyle (database);

        items = new ItemStore (database);
        selection = new Selection (items);
        undo_stack = new UndoStack (items);
    }

    public Gee.Collection<Item> get_items_intersecting_rect (Graphene.Rect rect) {
        return items.get_intersecting_rect (rect);
    }

    public void add_item (Item item) {
        items.add (item);
        undo_stack.notify_item_added (item);
    }

    public void remove_item (Item item) {
        items.remove (item);
        undo_stack.notify_item_removed (item);
    }

    public Gee.List<Page> calculate_pages () {
        var all_items = items.get_all ();
        var full_bounds = Item.compute_bounds (all_items);
        return document_style.page_format.calculate_pages (full_bounds);
    }

    public void select_items (Gee.Collection<Item> to_select) {
        selection.select (to_select);
    }

    public void transform_selection (Gsk.Transform transform) {
        selection.transform (transform);
    }

    public void commit_selection () {
        Gee.Collection<Item> removed_items, added_items;
        selection.commit (out removed_items, out added_items);
        undo_stack.notify_selection_committed (removed_items, added_items);
    }

    public void delete_selection () {
        Gee.Collection<Item> removed_items;
        selection.delete (out removed_items);
        undo_stack.notify_selection_committed (removed_items, new Gee.ArrayList<Item> ());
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
    }
}
