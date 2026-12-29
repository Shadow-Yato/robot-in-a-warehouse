#include <chrono>
#include <conio.h>
#include <cstdlib>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <string>
#include <thread>
#include <vector>
 
const std::size_t MAX_WIDTH = 22;
const std::size_t MAX_HEIGHT = 26;
 
using Map = std::vector<std::string>;  // только стены, пол и цели
 
struct Point {
    int x;
    int y;
};
 
struct State {
    Point robot;
    std::vector<Point> boxes;
};
 
struct Level {
    Map map;
    State start;
};
Level parseLevel(const std::vector<std::string>& rows) {
    if (rows.empty() || rows.size() > MAX_HEIGHT || rows[0].empty()
        || rows[0].size() > MAX_WIDTH) {
        throw std::runtime_error("Level must be up to 22 columns and 26 rows");
    }
 
    Level level;
    int robots = 0;
    std::size_t goals = 0;
    for (int y = 0; y < static_cast<int>(rows.size()); ++y) {
        if (rows[y].size() != rows[0].size()) {
            throw std::runtime_error("Level must be a rectangle");
        }
        std::string mapRow;
        for (int x = 0; x < static_cast<int>(rows[y].size()); ++x) {
            char symbol = rows[y][x];
            if (std::string("#@$.*+ ").find(symbol) == std::string::npos) {
                throw std::runtime_error("Unknown symbol in level");
            }
            if (symbol == '@' || symbol == '+') {
                level.start.robot = {x, y};
                ++robots;
            }
            if (symbol == '$' || symbol == '*') {
                level.start.boxes.push_back({x, y});
            }
            if (symbol == '.' || symbol == '+' || symbol == '*') {
                mapRow += '.';
                ++goals;
            } else {
                mapRow += symbol == '#' ? '#' : ' ';
            }
        }
        level.map.push_back(mapRow);
    }
 
    if (robots != 1 || level.start.boxes.empty() || level.start.boxes.size() != goals) {
        throw std::runtime_error("Need one robot and equal boxes and targets");
    }
    return level;
}
Level loadLevel(const std::string& fileName) {
    std::ifstream file(fileName);
    if (!file) {
        throw std::runtime_error("Cannot open file: " + fileName);
    }
 
    std::vector<std::string> rows;
    std::string row;
    while (rows.size() <= MAX_HEIGHT && std::getline(file, row)) {
        if (!row.empty() && row.back() == '\r') {
            row.pop_back();
        }
        if (rows.empty() && row.compare(0, 3, "\xEF\xBB\xBF") == 0) {
            row.erase(0, 3);
        }
        rows.push_back(row);
    }
    return parseLevel(rows);
}
Level chooseLevel() {
    const std::vector<std::string> builtIn = {
        "###########",
        "#    #    #",
        "#  $   .  #",
        "# @  #    #",
        "#  $   .  #",
        "#    #    #",
        "###########"
    };
 
    std::cout << "1 - Built-in level\n2 - Load level.txt\n3 - Load another file\n";
    while (true) {
        std::cout << "Select level: ";
        std::string choice;
        if (!std::getline(std::cin >> std::ws, choice)) {
            std::exit(1);
        }
        try {
            if (choice == "1") {
                return parseLevel(builtIn);
            }
            if (choice == "2") {
                return loadLevel("level.txt");
            }
            if (choice == "3") {
                std::cout << "File path: ";
                std::string fileName;
                std::getline(std::cin >> std::ws, fileName);
                return loadLevel(fileName);
            }
            std::cout << "Enter 1, 2 or 3\n";
        } catch (const std::runtime_error& error) {
            std::cout << error.what() << '\n';
        }
    }
}
int findBox(const State& state, int x, int y) {
    for (int i = 0; i < static_cast<int>(state.boxes.size()); ++i) {
        if (state.boxes[i].x == x && state.boxes[i].y == y) {
            return i;
        }
    }
    return -1;
}
 
bool isWall(const Map& map, int x, int y) {
    return y < 0 || y >= static_cast<int>(map.size())
        || x < 0 || x >= static_cast<int>(map[0].size()) || map[y][x] == '#';
}
 
bool tryMove(const Map& map, State& state, int dx, int dy) {
    int x = state.robot.x + dx;
    int y = state.robot.y + dy;
    if (isWall(map, x, y)) {
        return false;
    }
 
    int box = findBox(state, x, y);
    if (box != -1) {
        if (isWall(map, x + dx, y + dy) || findBox(state, x + dx, y + dy) != -1) {
            return false;
        }
        state.boxes[box] = {x + dx, y + dy};
    }
    state.robot = {x, y};
    return true;
}
bool isSolved(const Map& map, const State& state) {
    for (const Point& box : state.boxes) {
        if (map[box.y][box.x] != '.') {
            return false;
        }
    }
    return true;
}
 
void draw(const Map& map, const State& state, std::size_t moves) {
    std::system("cls");
    for (int y = 0; y < static_cast<int>(map.size()); ++y) {
        for (int x = 0; x < static_cast<int>(map[y].size()); ++x) {
            bool target = map[y][x] == '.';
            char symbol = map[y][x];
            if (state.robot.x == x && state.robot.y == y) {
                symbol = target ? '+' : '@';
            } else if (findBox(state, x, y) != -1) {
                symbol = target ? '*' : '$';
            }
            std::cout << symbol << ' ';
        }
        std::cout << '\n';
    }
    std::cout << "\nMoves: " << moves << '\n'
              << "@ robot  $ box  . target  * box on target  + robot on target\n"
              << "Arrows - move, Z - undo, R - replay, Space - restart, Esc - quit\n";
}
 
// Возвращает false, если во время повтора нажали Esc
bool showReplay(const Map& map, const std::vector<State>& history) {
    for (std::size_t i = 0; i < history.size(); ++i) {
        draw(map, history[i], i);
        std::cout << "Replaying: " << i << " / " << history.size() - 1 << '\n';
        std::this_thread::sleep_for(std::chrono::milliseconds(300));
        while (_kbhit()) {
            if (_getch() == 27) {
                return false;
            }
        }
    }
    return true;
}
int main() {
    const Level level = chooseLevel();
    std::vector<State> history = {level.start};  // последний элемент - текущее состояние
    bool running = true;
 
    while (running) {
        draw(level.map, history.back(), history.size() - 1);
        bool solved = isSolved(level.map, history.back());
        if (solved) {
            std::cout << "Level complete! Z - undo last move\n";
        }
 
        int key = _getch();
        if (key == 27) {
            running = false;
        } else if (key == ' ') {
            history.resize(1);
        } else if ((key == 'z' || key == 'Z') && history.size() > 1) {
            history.pop_back();
        } else if ((key == 'r' || key == 'R') && history.size() > 1) {
            running = showReplay(level.map, history);
        } else if (key == 0 || key == 224) {
            int arrow = _getch();
            int dx = arrow == 77 ? 1 : (arrow == 75 ? -1 : 0);
            int dy = arrow == 80 ? 1 : (arrow == 72 ? -1 : 0);
            State next = history.back();
            if (!solved && (dx != 0 || dy != 0) && tryMove(level.map, next, dx, dy)) {
                history.push_back(next);
            }
        }
    }
    return 0;
}
