#include <print>
#include <stdexcept>      // Provides 'std::runtime_error'
#include <cstdio>         // IWYU pragma: keep (Provides 'stderr')
#include <string>         // Provides 'std::string'
#include <fstream>        // Provides 'std::ifstream'
#include <vector>         // Provides 'std::vector'
#include <unordered_map>  // Provides 'std::unordered_map'
#include <utility>        // Provides 'std::pair'
#include <algorithm>      // Provides 'std::ranges::sort'
#include <cstdint>        // Provides 'std::int64_t'
#include <cstddef>        // Provides 'std::size_t'
#include <iterator>       // Provides 'std::distance' and 'std::iter_difference_t'


std::vector<int> readInput(const std::string& fileName) {
    // RAII: the stream opens the file on construction and closes it on destruction,
    // even if an exception causes the function to exit early.
    std::ifstream file{fileName};
    std::vector<int> puzzleInput;
    int number;

    // By default, a failed open sets a stream flag. Throw explicitly so the
    // caller can distinguish a missing file from a valid but empty one.
    if (!file.is_open()) {
        throw std::runtime_error("Could not open the following file: " + fileName);
    }

    // >> reads the next integer AND lets the loop test whether the read succeeded.
    // We assume valid puzzle input: malformed text would also stop this loop.
    while (file >> number) {
        // Store a copy so the next read can safely reuse number.
        puzzleInput.push_back(number);
    }

    // Return by value: the compiler can construct the vector directly in the
    // caller (NRVO). Otherwise the vector moves its storage to the result.
    return puzzleInput;
}

// const& lets us read the caller's vector without copying it or changing it.
std::unordered_map<int, int> countFrequencies(const std::vector<int>& input) {
    // One entry per distinct ID: the key is the ID and the value is its count.
    std::unordered_map<int, int> frequencies;
    for (const int& element : input) {
        // For a new ID, operator[] inserts an int initialized to 0.
        // The same increment counts both the first occurrence and later ones.
        frequencies[element] += 1;
    }

    return frequencies;
}

// Original implementations for comparison with multiplyIDs below. Both use
// the same descending order; only the direction of traversal changes.
std::int64_t solvePart1(const std::vector<std::pair<int, int>>& sortedFrequencies) {
    constexpr std::size_t TOP_N = 3;

    if (sortedFrequencies.size() < TOP_N) {
        throw std::runtime_error("Not enough distinct container IDs.");
    }

    std::int64_t result = 1;
    // The range is half-open: stop at begin() + 3, so we visit indices 0, 1, 2.
    const auto stoppingCondition = sortedFrequencies.begin() + TOP_N;

    for (auto it = sortedFrequencies.begin(); it != stoppingCondition; ++it) {
        result *= it->first;
    }

    return result;
}

std::int64_t solvePart2(const std::vector<std::pair<int, int>>& sortedFrequencies) {
    constexpr std::size_t TOP_N = 3;

    if (sortedFrequencies.size() < TOP_N) {
        throw std::runtime_error("Not enough distinct container IDs.");
    }

    std::int64_t result = 1;
    // rbegin() points to the last pair. Incrementing a reverse iterator
    // moves toward the front of the vector, so the loop still uses ++it.
    const auto stoppingCondition = sortedFrequencies.rbegin() + TOP_N;

    for (auto it = sortedFrequencies.rbegin(); it != stoppingCondition; ++it) {
        result *= it->first;
    }

    return result;
}

// Multiply the first three IDs in [first, last). The compiler deduces Iterator
// from each call, so the same loop works in either direction.
// Passing iterators by value copies their positions, not the vector or its pairs.
template <typename Iterator>
std::int64_t multiplyIDs(Iterator first, Iterator last) {
    // Use the iterator's signed distance type to match std::distance.
    constexpr std::iter_difference_t<Iterator> TOP_N = 3;
    const auto iteratorDistance = std::distance(first, last);

    // Check before forming first + TOP_N: even creating an iterator beyond
    // the end of the vector is undefined behavior.
    if (iteratorDistance < TOP_N) {
        throw std::runtime_error("Not enough distinct container IDs.");
    }

    // A 64-bit accumulator makes each multiplication use 64-bit arithmetic.
    std::int64_t result = 1;
    // Adding an offset requires random-access iterators, which vector provides.
    const auto stoppingCondition = first + TOP_N;

    // 'first' is the local iterator; first->first is the ID in the current pair.
    for (; first != stoppingCondition; ++first) {
        result *= first->first;
    }

    return result;
}


int main() {
    const std::string fileName = "01_input.txt";

    try {
        const std::vector<int> puzzleInput = readInput(fileName);
        std::println("Input: {}", puzzleInput);

        // 'size()' counts stored elements; only indices below size() are valid.
        // 'capacity()' counts how many elements fit before the vector must reallocate.
        // 'capacity() * sizeof(int)' gives the buffer size in bytes, including unused slots.
        // std::println(
        //     "Size: {}\n"
        //     "Capacity: {}\n"
        //     "Memory: {} bytes",
        //     puzzleInput.size(),
        //     puzzleInput.capacity(),
        //     puzzleInput.capacity() * sizeof(int)
        // );

        // For n input IDs and k distinct IDs, counting takes O(n) on average
        // and sorting the k pairs takes O(k log k) comparisons.
        const std::unordered_map<int, int> frequencies = countFrequencies(puzzleInput);
        std::println("Frequencies: {}", frequencies);

        // Map entries have const keys and no guaranteed iteration order.
        // Copy [begin(), end()) into a vector of pairs we can rearrange freely.
        std::vector<std::pair<int, int>> frequenciesList(
            frequencies.begin(), frequencies.end()
        );
        std::println("List of frequencies: {}", frequenciesList);

        // Structured bindings name each pair's members: containerId is first,
        // frequency is second. const auto& lets us read them without copying the pair.
        // for (const auto& [containerId, frequency] : frequenciesList) {
        //     std::println(
        //         "containerId: {}, "
        //         "frequency: {}",
        //         containerId,
        //         frequency
        //     );
        // }

        // Sort in place once: most frequent IDs at the front, least at the back.
        // The comparator must return false for ties, so use > rather than >=.
        std::ranges::sort(
            frequenciesList,
            // [] captures nothing: the two parameters supply everything we need.
            [](const std::pair<int, int>& a, const std::pair<int, int>& b) -> bool {  // 'const auto&' can also be used for the parameter's type
                return a.second > b.second;
            }
        );

        std::println("Sorted frequencies: {}", frequenciesList);

        // std::println("Solution part 1 (repeated functions): {}", solvePart1(frequenciesList));
        // std::println("Solution part 2 (repeated functions): {}", solvePart2(frequenciesList));

        std::println("Solution part 1 (template function): {}", multiplyIDs(frequenciesList.begin(), frequenciesList.end()));
        std::println("Solution part 2 (template function): {}", multiplyIDs(frequenciesList.rbegin(), frequenciesList.rend()));
    }

    // Catch by const reference to avoid copying the exception. Send diagnostics
    // to stderr and report failure to the shell with a nonzero exit status.
    catch (const std::runtime_error& error) {
        std::println(stderr, "{}", error.what());
        return 1;
    }

    return 0;
}
