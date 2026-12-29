/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2026 Leonhard Kargl <leo.kargl@proton.me>
 */

public class Paper.Selection : Object {
    public ItemStore items { private get; construct; }

    public bool is_empty { get { return selected_items.is_empty; } }

    private Gee.HashSet<Item> selected_items = new Gee.HashSet<Item> ();
    private Gsk.Transform current_transform;

    public Selection (ItemStore items) {
        Object (items: items);
    }

    construct {
        current_transform = new Gsk.Transform ();
    }

    public void select (Gee.Collection<Item> items) {
        foreach (var item in items) {
            selected_items.add (item);
        }

        notify_property ("is-empty");
    }

    public void transform (Gsk.Transform transform) {
        current_transform = current_transform.transform (transform);
    }

    public Gsk.Transform get_current_transform () {
        return current_transform;
    }

    public bool is_item_selected (Item item) {
        return selected_items.contains (item);
    }

    public void commit (out Gee.Collection<Item> removed_items, out Gee.Collection<Item> added_items) {
        removed_items = new Gee.ArrayList<Item> ();
        added_items = new Gee.ArrayList<Item> ();

        /* If it's identity we can just leave the items in place. This also makes sure
           we don't create unnecessary undo operations. */
        if (current_transform.get_category () != IDENTITY) {
            foreach (var item in selected_items) {
                var transformed_item = item.copy_transformed (current_transform);

                items.remove (item);
                items.add (transformed_item);

                removed_items.add (item);
                added_items.add (transformed_item);
            }
        }

        selected_items.clear ();

        current_transform = new Gsk.Transform ();

        notify_property ("is-empty");
    }

    public void delete (out Gee.Collection<Item> removed_items) {
        removed_items = new Gee.ArrayList<Item> ();

        foreach (var item in selected_items) {
            items.remove (item);
            removed_items.add (item);
        }

        selected_items.clear ();

        current_transform = new Gsk.Transform ();

        notify_property ("is-empty");
    }

    /**
     * Returns a copy of items so that the origin of their combined bounds is at 0,0.
     * You should probably clear the selection afterwards with commit ().
     */
    public Gee.Collection<Item>? copy_items () {
        if (selected_items.is_empty) {
            return null;
        }

        var bounds = get_bounds ();
        var transform = new Gsk.Transform ().translate ({ -bounds.origin.x, -bounds.origin.y });

        var copied_items = new Gee.ArrayList<Item> ();

        foreach (var item in selected_items) {
            copied_items.add (item.copy_transformed (transform));
        }

        return copied_items;
    }

    public Graphene.Rect? get_bounds () {
        if (selected_items.is_empty) {
            return null;
        }

        var original_bounds = Item.compute_bounds (selected_items);
        return current_transform.transform_bounds (original_bounds);
    }
}
