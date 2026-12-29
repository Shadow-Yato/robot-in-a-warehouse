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
