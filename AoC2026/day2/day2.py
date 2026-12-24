def read_input(file_path: str) -> list[str]:
    input_list = []
    with open(file_path, "r") as file:
        content = file.read().rstrip()
        for char in content:
            input_list.append(char)

    return input_list


waypoints: dict(str, int) = {
    'r': 6,
    'o': 1,
    'y': 2,
    'g': 3,
    'b': 4,
    'v': 5,
}

def main() -> None:
    # Start at 'r'
    # Distance to 'o' : 1
    # Distance to 'y' : 2
    # Distance to 'g' : 3
    # Distance to 'b' : 4
    # Distance to 'v' : 5
    # Distance to 'r' : 6
    # ...
    # Examples for input 'roygbv':
    # obbvb : sum(1 + 3 + 6 + 1 + 5) = 16
    # roygbv: sum(6 + 1 + 1 + 1 + 1 + 1) = 11

    input = read_input("01_input_test.txt")
    print(input)

    print(waypoints)


if __name__ == "__main__":
    main()
