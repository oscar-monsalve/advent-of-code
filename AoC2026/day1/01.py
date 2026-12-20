# TODO: print both part 1 and part 2

def read_input(file_path: str) -> list[int]:
    input_list = []
    with open(file_path, "r") as file:
        for line in file:
            input_list.append(int(line))

    return input_list


def count_frequencies(puzzle_input: list[int]) -> dict[int, int]:
    # Keep a running count for each ID so it only needs one pass through the input.
    freq_dict: dict[int, int] = {}
    for container_id in puzzle_input:
        if container_id not in freq_dict:
            freq_dict[container_id] = 1
        else:
            freq_dict[container_id] += 1

    return freq_dict


def solution_part_1_and_2(sorted_tuple_ids: list[tuple[int, int]]) -> int:
    TOP_N = 3
    top_n_tuples = sorted_tuple_ids[:TOP_N]

    result = 1
    for container_id, _ in top_n_tuples:
        result *= container_id

    return result


def main() -> None:
    puzzle_input: list[int] = read_input("01_input.txt")
    # print(puzzle_input)

    freq_dict: dict[int, int] = count_frequencies(puzzle_input)
    # print(f"Unsorted dict: {freq_dict}")

    sorted_frequencies: list[tuple[int, int]] = sorted(
        freq_dict.items(),
        key=lambda item: item[1],  # Get the frequency at index 1 from the tuple(key, val)
        reverse=False  # Part 2 asks for the least often IDs, so reverse would be False
    )
    # print(f"Sorted dict: {sorted_frequencies}")

    part1 = solution_part_1_and_2(sorted_frequencies)
    print(part1)


if __name__ == "__main__":
    main()
