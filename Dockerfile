FROM ros:lyrical-ros-base

RUN apt-get update && apt-get install -y \
    build-essential cmake git mesa-utils \
    libglm-dev libsdl2-dev libfreetype6-dev \
    python3-colcon-common-extensions \
 && rm -rf /var/lib/apt/lists/*

# Stonefish library
WORKDIR /opt
RUN git clone https://github.com/patrykcieslak/stonefish.git && \
    cd stonefish && mkdir build && cd build && \
    cmake -DCMAKE_BUILD_TYPE=Release .. && \
    make -j6 && make install && ldconfig

# ROS 2 workspace with stonefish_ros2
WORKDIR /ws/src
RUN git clone https://github.com/patrykcieslak/stonefish_ros2.git

# Patch for Lyrical: rclcpp::get_logging_directory() was renamed
RUN sed -i 's|rclcpp::get_logging_directory().string()|std::filesystem::path(rclcpp::get_log_directory()).string()|' \
      /ws/src/stonefish_ros2/src/stonefish_ros2/ROS2SimulationManager.cpp && \
    sed -i '0,/#include/s|#include|#include <filesystem>\n#include|' \
      /ws/src/stonefish_ros2/src/stonefish_ros2/ROS2SimulationManager.cpp

WORKDIR /ws
RUN apt-get update && \
    rosdep update --rosdistro lyrical && \
    rosdep install --from-paths src --ignore-src -y --rosdistro lyrical \
        --skip-keys "pcl" && \
    apt-get install -y libpcl-dev ros-lyrical-pcl-conversions && \
    rm -rf /var/lib/apt/lists/*

COPY ament_compat.cmake /ws/ament_compat.cmake

RUN . /opt/ros/lyrical/setup.sh && \
    colcon build --cmake-args -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_PROJECT_INCLUDE=/ws/ament_compat.cmake -Wno-dev
