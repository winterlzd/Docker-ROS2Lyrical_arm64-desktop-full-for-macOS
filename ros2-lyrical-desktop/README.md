# ROS 2 Lyrical Luth · 桌面镜像（arm64v8 + XQuartz）

基于 [`arm64v8/ros:lyrical`](https://hub.docker.com/r/arm64v8/ros)（ROS 2 最新 LTS，2026-05 发布，基于 Ubuntu 26.04 Resolute）制作的开箱即用镜像，预装 `ros-lyrical-desktop-full`（RViz2 / rqt / Gazebo / Nav2 / MoveIt2 / turtlesim），针对 **Apple Silicon (M1/M2/M3/M4) Mac + XQuartz** 优化。

---

## 1. 系统要求

| 组件 | 要求 |
| --- | --- |
| 主机 | Apple Silicon Mac（arm64） |
| 容器运行时 | [OrbStack](https://orbstack.dev/)（推荐）或 Docker Desktop for Mac |
| X 服务器 | [XQuartz](https://www.xquartz.org/) 2.8+ 或 [XQuartz via Homebrew](https://formulae.brew.sh/cask/xquartz) |
| 磁盘 | ≥ 15 GB（镜像 + 后续 overlay 空间） |
| 内存 | 容器建议分配 ≥ 4 GB（Gazebo 8 GB+ 更稳） |

> **为什么用 OrbStack？** Apple Silicon 上 OrbStack 启动比 Docker Desktop 快 2-3 倍，CPU/内存占用更低，对 `linux/arm64` 镜像支持更原生化。如果已装 Docker Desktop 也完全能用。

---

## 2. 一键启动

```bash
cd /Users/zhendong/Downloads/ros2-lyrical-desktop

# 首次：配置 XQuartz（自动写入偏好设置并重启）
./scripts/xquartz-setup.sh

# 进入容器（首次会自动构建镜像，5-15 分钟）
./scripts/run.sh

# 容器内直接跑 GUI 程序（无需进入 shell）
./scripts/run.sh rviz2
./scripts/run.sh rqt
./scripts/run.sh gazebo
./scripts/run.sh ros2 run turtlesim turtlesim_node
```

构建完成后启动只要几秒。

---

## 3. 详细步骤

### 3.1 安装与配置 XQuartz

#### 自动（推荐）
```bash
./scripts/xquartz-setup.sh
```

#### 手动
1. 安装：`brew install --cask xquartz`
2. 打开 XQuartz → **XQuartz → Preferences → Security**：
   - ✅ **Allow connections from network clients**
3. **完全退出** XQuartz（`Cmd-Q`，不是关闭窗口），再重新打开
4. 终端执行：`xhost + 127.0.0.1`

### 3.2 构建镜像

```bash
docker build --platform linux/arm64 -t ros2-lyrical-desktop:arm64 .
```

或用 docker compose：
```bash
docker compose build
```

### 3.3 启动容器

#### 用 `run.sh`（推荐）
```bash
./scripts/run.sh                  # 进入 bash
./scripts/run.sh rviz2            # 直接跑 RViz2
./scripts/run.sh bash -c "ros2 topic list"   # 一次性命令
```

#### 用 `docker compose`
```bash
docker compose run --rm ros2-lyrical-desktop                    # 交互式 shell
docker compose run --rm ros2-lyrical-desktop rviz2             # 跑 RViz2
```

#### 手动 docker run
```bash
docker run -it --rm \
  --name ros2-lyrical \
  --network host \
  --privileged \
  -e DISPLAY=host.docker.internal:0 \
  -e QT_X11_NO_MITSHM=1 \
  -e LIBGL_ALWAYS_SOFTWARE=1 \
  -v /tmp/.X11-unix:/tmp/.X11-unix:rw \
  -v $HOME/.Xauthority:/root/.Xauthority:ro \
  -v $(pwd)/ros_ws:/root/ros_ws \
  ros2-lyrical-desktop:arm64 \
  bash
```

---

## 4. 验证安装

进入容器后：

```bash
# 1. ROS 版本
ros2 --help 2>&1 | head -3
#   usage: ros2 [-h] ...

# 2. 启动 turtlesim（小乌龟）
ros2 run turtlesim turtlesim_node
#   应该看到 XQuartz 窗口里出现一只小海龟

# 3. 启动 RViz2
rviz2
#   应该弹出 RViz2 主窗口

# 4. 检查环境
echo $ROS_DISTRO          # → lyrical
echo $ROS_VERSION         # → 2.x
which rviz2               # → /opt/ros/lyrical/bin/rviz2

# 5. Gazebo Simulator（Gz Sim，新一代 Gazebo）
gz sim
#   应该弹出 Gz Sim 主窗口（ROS 2 Iron 起桌面装的是新 Gz，gazebo 旧命令已停更）
```

### Gazebo 命令速查（Gz Sim / 新 Gazebo）

ROS 2 Lyrical 桌面镜像里**没有** `gazebo` 命令——从 Iron 起 Gazebo Classic
已经停更，桌面装的是新一代 Gz Sim（Ignition 继任者），通过 `ros_gz_sim` 系列包提供。

| 想做的事 | 命令 |
| --- | --- |
| 起一个空场景 | `gz sim`（带 GUI）/ `gz sim -s empty.sdf`（仅 server） |
| ROS 2 方式启动 | `ros2 launch ros_gz_sim gz_sim.launch.py gz_args:='empty.sdf -r'` |
| 加载 SDF | `gz sim /path/to/your.sdf` |
| 在仿真里建实体 | `ros2 run ros_gz_sim create -world default -file my.sdf` |
| ROS 桥接（topic ↔ gz topic） | `ros2 run ros_gz_bridge parameter_bridge /clock@rosgraph_msgs/msg/Clock[ignition.msgs/Clock` |
| 查仿真内话题 | `gz topic -l` |
| 跑 ros_gz 示例 | `ros2 launch ros_gz_sim_demos ...` |

### 跑一个 talker/listener demo

```bash
# 终端 1（容器内）
ros2 run demo_nodes_cpp talker

# 终端 2（容器内，新开一个 docker compose run）
ros2 run demo_nodes_py listener
#   应该看到 [INFO] [listener]: I heard: ...
```

---

## 5. 工作空间

`./ros_ws/` 目录被挂载到容器的 `/root/ros_ws/`，代码在两边同步：

```bash
# 容器内
cd /root/ros_ws/src
ros2 pkg create --build-type ament_cmake my_robot
cd /root/ros_ws
colcon build --symlink-install
source install/setup.bash
ros2 run my_robot my_node
```

---

## 6. 常见问题

### Q1: 启动后 XQuartz 报错 `Cannot open display`
1. 确认 XQuartz 已启动：`pgrep -x Xquartz`
2. 确认 `xhost + 127.0.0.1` 已执行
3. 确认 XQuartz 偏好设置里允许了网络客户端，并**完全退出重启过一次**
4. 容器内 `echo $DISPLAY` 应为 `host.docker.internal:0`
5. OrbStack 用户：网络模式已设为 `host`，`host.docker.internal` 应当能解析

### Q2: RViz2 黑屏 / OpenGL 错误
环境变量 `LIBGL_ALWAYS_SOFTWARE=1` 已默认开启（强制软渲染）。如果仍有报错：
```bash
# 容器内手动测试
glxinfo | head -20
# 应当看到 "direct rendering: Yes (Software)" 之类的输出
```

### Q3: Gazebo 启动很慢或卡在 Loading...
Gazebo 需要下载模型。预下载：
```bash
# 容器内
mkdir -p ~/.gazebo/models
# 复制基础模型 / 或者使用 web 下载
# 较新版本的 gazebo 改用 gz sim
gz sim --version
```

### Q4: 中文 / 中文目录乱码
镜像已装 `fonts-noto-cjk` + `zh_CN.UTF-8` locale，容器内：
```bash
export LANG=zh_CN.UTF-8
export LC_ALL=zh_CN.UTF-8
```

### Q5: 端口冲突（ROS_DOMAIN_ID 撞了）
容器内：
```bash
export ROS_DOMAIN_ID=42   # 改成任意 0-101/215 之间的数字
```

### Q6: 想用真实 GPU（不是软件渲染）
macOS 上 Docker 引擎没有 NVIDIA 透传，所以 Apple Silicon 跑 ROS 只能软渲染。如果是用 Linux + NVIDIA，可以把 `LIBGL_ALWAYS_SOFTWARE=1` 改为 `0` 并加 `--gpus all`。

### Q6b: `gz sim` / `rviz2` / `glxinfo` 报 `No matching fbConfigs or visuals found`
这是 **macOS + XQuartz + Docker 容器** 的硬限制（不是配置问题）：

- XQuartz 的 GLX 只提供 **Indirect software rendering**，没有 DRI3/DRI2，没有 EGL
- 容器里 Mesa 客户端的 `drisw` / `glx` 都找不到 fbConfig
- `LIBGL_ALWAYS_SOFTWARE=1` 救不了——它只影响 `libGL.so` 的 indirect 路径，不影响 Qt6 RHI（`QSGRenderLoop`）这条直接 GLX 路径
- 表现：`glxinfo` / `rviz2` / `gz sim` / `rqt` 中任何带 OpenGL 的工具都崩

**推荐架构**（绕开 X11 OpenGL 转发）：

| 想做的事 | 在 macOS 上用什么 | 容器里跑什么 |
| --- | --- | --- |
| ROS 2 topic 可视化 | [Foxglove Studio](https://foxglove.dev/)（原生 macOS 客户端，走 WebSocket）| `ros2 launch foxglove_bridge foxglove_bridge_launch.xml`（需要先装镜像里没装的 foxglove bridge，见下）|
| 跑 Gz Sim 仿真 | 同上 / 终端 | `gz sim -s empty.sdf` headless server |
| 简单 2D X11 工具 | XQuartz 直接显示 | `turtlesim_node` / `rqt -m` 文字视图（**不**带 3D）|

**最干净的方案**：装 Foxglove Studio + 容器里跑 Foxglove Bridge，绕过 X11 OpenGL 转发：

```bash
# 1) macOS 上装 Foxglove Studio: https://foxglove.dev/download
# 2) 容器内装 Foxglove Bridge（ros-lyrical-foxglove-bridge）
./scripts/run.sh bash -c "apt-get update && apt-get install -y ros-lyrical-foxglove-bridge"
# 3) 跑
./scripts/run.sh bash -c "ros2 launch foxglove_bridge foxglove_bridge_launch.xml port:=8765"
# 4) Foxglove Studio 里连 ws://localhost:8765
```

**另一个干净方案**：macOS 上 brew 装 ROS 2 Lyrical native（带 RViz2 原生 ARM64），跟容器内仿真通过 `ROS_DOMAIN_ID=0` 跨进程通信（容器已用 host 网络）：

```bash
brew install roslyrical/ros/ros-humble-desktop  # 或对应 lyrical 包
# 然后 macOS 终端直接 rviz2，容器内跑 gz sim -s
```

**不推荐**：
- 在 macOS 上折腾 GLX 转发（XQuartz 多年都没改，社区方案都脆弱）
- 装 Mesa OSMesa 重新编译 Gz Sim（投入产出比极低）

### Q7: 想换 ROS 2 版本（Humble / Jazzy / Kilted）
编辑 `Dockerfile` 把 `FROM arm64v8/ros:lyrical` 改为：
- `arm64v8/ros:humble`（Ubuntu 22.04，长期支持）
- `arm64v8/ros:jazzy`（Ubuntu 24.04）
- `arm64v8/ros:kilted`（Ubuntu 24.04）
- `arm64v8/ros:rolling`（滚动版）

把 `apt install ros-${ROS_DISTRO}-desktop-full` 中的 `${ROS_DISTRO}` 同步改掉。

---

## 7. 目录结构

```
ros2-lyrical-desktop/
├── Dockerfile              # 镜像定义
├── docker-compose.yml      # Compose 配置
├── README.md               # 本文档
├── scripts/
│   ├── run.sh              # 一键启动（自动构建+挂载+xhost）
│   └── xquartz-setup.sh    # XQuartz 自动配置
└── ros_ws/                 # 持久化工作空间（自动创建）
    └── src/
```

---

## 8. 进阶

### 多机 ROS 通信
容器已用 `host` 网络，宿主机 IP 即容器 IP，其他机器可通过 `ROS_DOMAIN_ID` 通信：
```bash
# 其他机器
export ROS_DOMAIN_ID=0
export ROS_DISCOVERY_SERVER=192.168.x.x:11811   # 可选，发现服务
ros2 topic list
```

### USB 设备（RealSense / 激光雷达 / 串口）
`run.sh` 会自动挂载 `/dev/ttyUSB*` `/dev/ttyACM*` `/dev/video*`。其他设备手动加：
```bash
docker run --device /dev/ttyUSB0:/dev/ttyUSB0 ...
```

### 自定义镜像
直接编辑 `Dockerfile`，按需增删 apt 包，例：
```dockerfile
RUN apt-get install -y ros-lyrical-ros2-control ros-lyrical-ros2-controllers \
    ros-lyrical-moveit ...
```

### 推送镜像到自己的仓库
```bash
docker tag ros2-lyrical-desktop:arm64 <your-registry>/ros2-lyrical-desktop:arm64
docker push <your-registry>/ros2-lyrical-desktop:arm64
```

---

## 9. 镜像内已装包一览

| 类别 | 包 |
| --- | --- |
| ROS 2 桌面 | `ros-lyrical-desktop-full`（含 rviz2、rqt、turtlesim、gazebo、navigation2、moveit、tf2_*、robot_state_publisher、joint_state_publisher、xacro、urdf、image_transport、point_cloud_transport、rosbag2、ros2_control、ros2_controllers、ros2 topic/srv/action/param CLI、etc.） |
| 构建 | `colcon-common-extensions`、`colcon-mixin`、`vcstool`、`argcomplete` |
| 客户端 | `git wget curl vim nano htop tmux bash-completion` |
| X11 | `libxcb-*`、`libxkbcommon-x11-0` |
| OpenGL | `mesa-utils`、`libgl1`、`libgl1-mesa-dri`、`libegl1`、`libgles2`、`libglu1-mesa` |
| 字体 | `fonts-dejavu`、`fonts-liberation`、`fonts-noto-cjk` |
| Locale | `en_US.UTF-8`、`zh_CN.UTF-8` |

---

## License

Apache-2.0（同 ROS 2 官方）。本仓库的 Dockerfile / 脚本归你自己所有。
