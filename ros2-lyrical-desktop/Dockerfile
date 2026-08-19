# =====================================================================
# ROS 2 Lyrical Luth (LTS) + 完整桌面 + XQuartz 开箱即用镜像
#   - 基础镜像: arm64v8/ros:lyrical  (Ubuntu 26.04 Resolute, ROS_BASE)
#   - 加装:     ros-lyrical-desktop-full  (RViz2 / rqt / Gazebo / Nav2 / MoveIt2 / turtlesim)
#   - 加装:     X11 客户端库、Mesa、Python 常用工具、colcon/rosdep 包装
#   - 目标:     Apple Silicon (arm64) Mac + OrbStack / Docker Desktop
#               通过 XQuartz 转发显示 GUI
# =====================================================================

FROM arm64v8/ros:lyrical

ARG DEBIAN_FRONTEND=noninteractive
ARG ROS_DISTRO=lyrical
ARG USER=ros
ARG UID=1000
ARG GID=1000

# ---- 一层装齐：ROS 桌面 + 开发工具 + X11/Mesa 客户端 ----
# ros-lyrical-desktop-full: rviz2 / rqt / turtlesim / gazebo / navigation2 / moveit
# libxcb-*                  : Qt / X11 客户端转发
# mesa-*                    : OpenGL 加速
# python3-colcon-*          : ROS2 标准构建工具
RUN apt-get update && apt-get install -y --no-install-recommends \
        # ---- ROS 2 完整桌面 ----
        ros-${ROS_DISTRO}-desktop-full \
        # ---- Foxglove Bridge（绕开 X11 OpenGL 转发的可视化方案）----
        ros-${ROS_DISTRO}-foxglove-bridge \
        # ---- 构建 / 开发工具 ----
        python3-colcon-common-extensions \
        python3-colcon-mixin \
        python3-rosdep \
        python3-vcstool \
        python3-pip \
        python3-argcomplete \
        git wget curl vim nano htop tmux \
        bash-completion \
        sudo locales ca-certificates \
        # ---- X11 客户端依赖（RViz2 / rqt / Gazebo 需要） ----
        libxcb-xinerama0 \
        libxcb-cursor0 \
        libxkbcommon-x11-0 \
        libxcb-icccm4 \
        libxcb-image0 \
        libxcb-keysyms1 \
        libxcb-randr0 \
        libxcb-render-util0 \
        libxcb-shape0 \
        libxcb-sync1 \
        libxcb-xfixes0 \
        libxcb-xkb1 \
        libxcb-render0 \
        libxcb-shm0 \
        # ---- OpenGL / Mesa ----
        mesa-utils \
        libgl1 \
        libgl1-mesa-dri \
        libegl1 \
        libgles2 \
        libglu1-mesa \
        # ---- 字体 ----
        fonts-dejavu \
        fonts-liberation \
        fonts-noto-cjk \
    && rm -rf /var/lib/apt/lists/* \
    && locale-gen en_US.UTF-8 zh_CN.UTF-8 \
    && update-locale LANG=en_US.UTF-8

# rosdep 初始化（国内网络可能失败，忽略）
RUN rosdep init || true

# ---- 创建非 root 用户 ----
# 容器里以非 root 跑对 XQuartz、ROS 工具链都更稳；默认仍以 root 启动，
# 方便 apt 安装和设备挂载。普通开发时可加 --user ros。
RUN groupadd -g ${GID} ${USER} 2>/dev/null || true \
    && useradd -m -u ${UID} -g ${GID} -s /bin/bash ${USER} 2>/dev/null || true \
    && echo "${USER} ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/${USER} \
    && chmod 0440 /etc/sudoers.d/${USER}

# ROS 工作空间
ENV ROS_WS=/root/ros_ws
RUN mkdir -p ${ROS_WS}/src

# ---- X11 / Qt 转发环境变量 ----
ENV DISPLAY=:0
ENV QT_X11_NO_MITSHM=1
ENV XDG_RUNTIME_DIR=/tmp/runtime-root
ENV LIBGL_ALWAYS_SOFTWARE=1

# ---- ROS 环境加载（base 镜像已有 /ros_entrypoint.sh 自动 source） ----
# 在 /etc/profile.d 加一份，方便手动 bash 进入时也能加载
RUN cat > /etc/profile.d/ros.sh <<'EOF'
# ROS 2 Lyrical 自动加载
source /opt/ros/lyrical/setup.bash 2>/dev/null

# colcon_cd：colcon cd 可以在工作空间之间快速切换
source /usr/share/colcon_cd/function/colcon_cd.sh 2>/dev/null
export _colcon_cd_root=/opt/ros/lyrical

# 如果用户工作空间已 build，加载 overlay
[ -f /root/ros_ws/install/setup.bash ] && source /root/ros_ws/install/setup.bash
[ -f /home/ros/ros_ws/install/setup.bash ] && source /home/ros/ros_ws/install/setup.bash

# argcomplete
eval "$(register-python-argcomplete3 ros2 2>/dev/null)"   || true
eval "$(register-python-argcomplete3 colcon 2>/dev/null)" || true

# 常用别名
alias cw='cd $( [ -n "$ROS_WS" ] && echo $ROS_WS || echo /root/ros_ws )'
alias rosdep-update='rosdep update --rosdistro=${ROS_DISTRO:-lyrical}'
EOF
RUN chmod +x /etc/profile.d/ros.sh

# 让所有交互式 shell 自动加载
RUN echo 'source /etc/profile.d/ros.sh' >> /root/.bashrc \
    && echo 'source /etc/profile.d/ros.sh' >> /etc/profile.d/bash.bashrc

# 默认工作目录
WORKDIR ${ROS_WS}

# 镜像元信息
LABEL org.opencontainers.image.title="ROS 2 Lyrical Luth Desktop (arm64v8 + XQuartz)"
LABEL org.opencontainers.image.description="开箱即用的 ROS 2 Lyrical 完整桌面镜像，预装 RViz2 / rqt / Gazebo / Nav2 / MoveIt2，针对 Apple Silicon + XQuartz 优化"
LABEL org.opencontainers.image.source="https://github.com/ros2/ros2"
LABEL org.opencontainers.image.licenses="Apache-2.0"

# 入口沿用 base 镜像的 /ros_entrypoint.sh（自动 source ROS 环境）
ENTRYPOINT ["/ros_entrypoint.sh"]
CMD ["bash"]
