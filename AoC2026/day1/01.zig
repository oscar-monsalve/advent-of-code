//! Day 1: count IDs once, then scan the counts twice to find the three most
//! and three least frequent IDs. Each scan keeps only its best three entries.

const std = @import("std");
const expectEqual = std.testing.expectEqual;
const expectError = std.testing.expectError;
const expectEqualDeep = std.testing.expectEqualDeep;

/// A snapshot of one map entry. Both fields are integers owned by this value.
const Container = struct { id: i32, frequency: u32 };

/// Determines which end of the frequency ranking to keep.
const Selection = enum {
    most,
    least,
};

/// Maps each container ID to its occurrence count.
const Frequencies = std.AutoHashMapUnmanaged(i32, u32);

/// Returns up to `n` distinct IDs and their counts. `.most` puts the highest
/// frequency first; `.least` puts the lowest frequency first.
/// If fewer than `n` IDs exist, the remaining slots are `null`.
/// Equal counts have no guaranteed order. If a tie crosses the cutoff,
/// which IDs are selected can depend on the map's iteration order.
///
/// The result is independent of `frequencies` and remains valid after the
/// caller deinitializes the map. No allocator or cleanup is needed for it.
fn selectContainers(comptime n: usize, comptime selection: Selection, frequencies: *const Frequencies) [n]?Container {
    // next() advances the iterator's position. We can keep the map read-only
    // while the iterator itself is mutable.
    var it = frequencies.iterator();

    // The length is part of the array's type, so n must be known at compile time.
    // Each slot is independently optional. @splat initializes all of them to null.
    var selected: [n]?Container = @splat(null);

    // next() returns ?Entry. The loop captures each Entry and stops on null.
    while (it.next()) |entry| {
        // Dereference the map's pointers once. Swapping this local copy later
        // keeps each ID paired with its count and leaves the map untouched.
        var candidate = Container{
            .id = entry.key_ptr.*,
            .frequency = entry.value_ptr.*,
        };

        // Keep the best entry first and all empty slots at the end.
        // Each map entry visits at most n slots, regardless of the map's size.
        // |*slot| gives us a *?Container so we can fill an empty slot in place.
        for (&selected) |*slot| {
            // slot.* is the optional itself. If occupied, |*current| captures
            // a *Container pointing to the value inside that same array slot.
            if (slot.*) |*current| {
                // comptime selection fixes which comparison to use. The counts
                // are read at runtime, and either comparison produces a bool.
                // Zig automatically dereferences current for field access.
                const should_swap = switch (selection) {
                    .most => candidate.frequency > current.frequency,
                    .least => candidate.frequency < current.frequency,
                };

                if (should_swap) {
                    // Swap whole containers to keep IDs paired with their counts.
                    // For .most, inserting 5 into [6, 4, 2] displaces 4, which
                    // then displaces 2. For .least, only the comparison changes.
                    std.mem.swap(Container, &candidate, current);
                }
                // Either way, try the next slot: candidate now holds the displaced
                // entry if we swapped, or the original challenger if we didn't.
            } else {
                // This else belongs to the optional capture. Only an empty slot
                // ends the search early: filling it leaves no entry to carry on.
                slot.* = candidate;
                break;
            }
        }
    }

    // Returning the array by value is safe. Returning a slice into this local
    // array would leave the caller pointing at storage whose lifetime has ended.
    return selected;
}

/// Returns the product of the selected container IDs.
/// Returns `error.InsufficientContainers` if any slot is `null`.
/// An empty slice produces 1, the multiplicative identity.
/// Each intermediate product must fit in `i64`.
fn multiplyIds(containers: []const ?Container) !i64 {
    var acc: i64 = 1;

    for (containers) |slot| {
        // orelse unwraps a present Container. A missing slot means the map
        // had fewer distinct IDs than requested, so reject the partial product.
        const container = slot orelse return error.InsufficientContainers;
        acc *= container.id;
    }

    return acc;
}

pub fn main(init: std.process.Init) !void {
    const file_name: []const u8 = "01_input.txt";
    // @embedFile reads at compile time. Its type is *const [N:0]u8, where N
    // counts the file's bytes and excludes the extra zero sentinel.
    const input = @embedFile(file_name);

    const allocator = init.gpa;

    // std.debug.print("Input: \n{s}", .{input});
    // std.debug.print("Type: {}\n", .{@TypeOf(input)});
    // std.debug.print("Length: {d}\n", .{input.len});
    // std.debug.print("First element: {d} (char 5 is decimal 53)\n", .{input[0]});
    // std.debug.print("First element: {c} (first char in input)\n", .{input[0]});

    // An unmanaged map stores no allocator. Supply the same allocator when
    // growing and freeing it. defer also runs if a later try returns an error.
    var frequencies: Frequencies = .empty;
    defer frequencies.deinit(allocator);

    // Experiment: put replaces an existing value. Run this separately to avoid
    // adding two extra occurrences of ID 57 to the puzzle counts.
    // try frequencies.put(allocator, 57, 1);
    // try frequencies.put(allocator, 57, 2);
    // std.debug.print("{}\n", .{frequencies});              // Map metadata
    // std.debug.print("{?}\n", .{frequencies.get(57)});     // 2, or null for a missing key
    // std.debug.print("{}\n", .{frequencies.contains(57)}); // true
    // std.debug.print("{d}\n", .{frequencies.count()});     // 1 distinct ID
    // std.debug.print("{d}\n", .{frequencies.available});   // More keys before growth
    // std.debug.print("{d}\n", .{frequencies.capacity()});  // Total hash table slots

    // Tokenization borrows slices of the embedded bytes and skips empty lines.
    // Only the iterator's position changes; no token needs a separate allocation.
    var tokens = std.mem.tokenizeScalar(u8, input, '\n');
    while (tokens.next()) |val| {
        // val is []const u8. Parse decimal digits; try propagates invalid input
        // or overflow through main's inferred error union (!void).
        const container_id = try std.fmt.parseInt(i32, val, 10);
        // std.debug.print("Token: {d}, Type: {}\n", .{ container_id, @TypeOf(container_id) });

        // Only a new ID starts at 0. Inserting it may grow the map and fail.
        // A const entry still holds a *u32, so we can update the count through
        // that pointer. Use it before another insertion could move the storage.
        const entry = try frequencies.getOrPutValue(allocator, container_id, 0);
        entry.value_ptr.* += 1;
    }

    // Both calls borrow the same completed map. Each gets its own iterator
    // and returns an independent array, so the second scan preserves the first.
    const top_three: [3]?Container = selectContainers(3, .most, &frequencies);
    const bottom_three: [3]?Container = selectContainers(3, .least, &frequencies);
    // std.debug.print("Array top_three: {any}\n", .{top_three});
    // std.debug.print("Array bottom_three: {any}\n", .{bottom_three});

    // Zig implicitly coerces *const [3]?Container into []const ?Container.
    // The slice borrows the array's memory without copying its elements.
    const part1 = try multiplyIds(&top_three);
    const part2 = try multiplyIds(&bottom_three);
    std.debug.print("Part 1: {d}\n", .{part1});
    std.debug.print("Part 2: {d}\n", .{part2});
}

test "multiplyIds multiplies three container IDs" {
    const containers = [_]?Container{
        .{ .id = 2, .frequency = 6 },
        .{ .id = 3, .frequency = 5 },
        .{ .id = 5, .frequency = 4 },
    };

    const result = try multiplyIds(&containers);
    try expectEqual(30, result);
}

test "multiplyIds returns the ID of a single container" {
    const containers = [_]?Container{
        .{ .id = 57, .frequency = 6 },
    };

    const result = try multiplyIds(&containers);
    try expectEqual(57, result);
}

test "multiplyIds returns zero when an ID is zero" {
    const containers = [_]?Container{
        .{ .id = 2, .frequency = 6 },
        .{ .id = 0, .frequency = 5 },
        .{ .id = 5, .frequency = 4 },
    };

    const result = try multiplyIds(&containers);
    try expectEqual(0, result);
}

test "multiplyIds returns one for an empty slice" {
    const containers = [_]?Container{};

    const result = try multiplyIds(&containers);
    try expectEqual(1, result);
}

test "multiplyIds returns an error for a missing container" {
    const containers = [_]?Container{
        .{ .id = 2, .frequency = 6 },
        null,
        .{ .id = 5, .frequency = 4 },
    };

    try expectError(error.InsufficientContainers, multiplyIds(&containers));
}

test "multiplyIds supports products exceeding i32" {
    const containers = [_]?Container{
        .{ .id = 30_000, .frequency = 6 },
        .{ .id = 60_000, .frequency = 5 },
        .{ .id = 90_000, .frequency = 4 },
    };

    const result = try multiplyIds(&containers);
    try expectEqual(162_000_000_000_000, result);
}

/// Creates a frequency map with predefined data for selection tests.
/// The caller owns the returned map and must call deinit() with
/// the same allocator. On failure, allocated resources are released.
fn createTestFrequencies(allocator: std.mem.Allocator) !Frequencies {
    var frequencies: Frequencies = .empty;
    errdefer frequencies.deinit(allocator);

    try frequencies.put(allocator, 10, 3);
    try frequencies.put(allocator, 20, 7);
    try frequencies.put(allocator, 30, 1);
    try frequencies.put(allocator, 40, 5);
    try frequencies.put(allocator, 50, 2);

    return frequencies;
}

test "selectContainers returns the three most frequent IDs" {
    const allocator = std.testing.allocator;

    var frequencies: Frequencies = try createTestFrequencies(allocator);
    defer frequencies.deinit(allocator);

    const expected = [3]?Container{
        .{ .id = 20, .frequency = 7 },
        .{ .id = 40, .frequency = 5 },
        .{ .id = 10, .frequency = 3 },
    };

    const result = selectContainers(3, .most, &frequencies);

    try expectEqualDeep(expected, result);
}

test "selectContainers returns the three least frequent IDs" {
    const allocator = std.testing.allocator;

    var frequencies: Frequencies = try createTestFrequencies(allocator);
    defer frequencies.deinit(allocator);

    const expected = [3]?Container{
        .{ .id = 30, .frequency = 1 },
        .{ .id = 50, .frequency = 2 },
        .{ .id = 10, .frequency = 3 },
    };

    const result = selectContainers(3, .least, &frequencies);

    try expectEqualDeep(expected, result);
}

test "selectContainers single candidate (n = 1)" {
    const allocator = std.testing.allocator;

    var frequencies: Frequencies = try createTestFrequencies(allocator);
    defer frequencies.deinit(allocator);

    const expected_most = [1]?Container{
        .{ .id = 20, .frequency = 7 },
    };
    const expected_least = [1]?Container{
        .{ .id = 30, .frequency = 1 },
    };

    const most = selectContainers(1, .most, &frequencies);
    const least = selectContainers(1, .least, &frequencies);

    try expectEqualDeep(expected_most, most);
    try expectEqualDeep(expected_least, least);
}

test "selectContainers more candidates than IDs" {
    const allocator = std.testing.allocator;

    var frequencies: Frequencies = try createTestFrequencies(allocator);
    defer frequencies.deinit(allocator);

    const expected = [6]?Container{
        .{ .id = 20, .frequency = 7 },
        .{ .id = 40, .frequency = 5 },
        .{ .id = 10, .frequency = 3 },
        .{ .id = 50, .frequency = 2 },
        .{ .id = 30, .frequency = 1 },
        null,
    };

    const result = selectContainers(6, .most, &frequencies);

    try expectEqualDeep(expected, result);
}

test "selectContainers empty map" {
    const allocator = std.testing.allocator;

    var frequencies: Frequencies = .empty;
    defer frequencies.deinit(allocator);

    const expected: [3]?Container = @splat(null);

    const result = selectContainers(3, .most, &frequencies);

    try expectEqualDeep(expected, result);
}

test "selectContainers equal frequencies" {
    const allocator = std.testing.allocator;

    var frequencies: Frequencies = .empty;
    defer frequencies.deinit(allocator);

    try frequencies.put(allocator, 10, 3);
    try frequencies.put(allocator, 20, 7);
    try frequencies.put(allocator, 30, 3);
    try frequencies.put(allocator, 40, 3);
    try frequencies.put(allocator, 50, 2);

    // We request all five distinct IDs, so every slot must be occupied.
    // Only the actual result needs optional elements.
    const expected = [5]Container{
        .{ .id = 20, .frequency = 7 },
        .{ .id = 30, .frequency = 3 },
        .{ .id = 40, .frequency = 3 },
        .{ .id = 10, .frequency = 3 },
        .{ .id = 50, .frequency = 2 },
    };

    const result = selectContainers(5, .most, &frequencies);

    // Compare frequencies by position, not IDs. The three IDs with count 3
    // can appear in any order because hash map iteration order isn't guaranteed.
    for (result, expected) |actual, wanted| {
        const container = actual orelse return error.UnexpectedNull;
        try expectEqual(wanted.frequency, container.frequency);
    }

    // Frequencies alone would let a duplicate ID hide a missing one. Search
    // the whole result for each expected (ID, frequency) pair, regardless of rank.
    for (expected) |wanted| {
        var matches: usize = 0;

        for (result) |actual| {
            const container = actual orelse return error.UnexpectedNull;
            // std.meta.eql compares both fields of the unwrapped Container.
            if (std.meta.eql(wanted, container)) {
                matches += 1;
            }
        }

        try expectEqual(1, matches);
    }
}
