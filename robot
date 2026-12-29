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
