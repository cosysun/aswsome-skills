#!/bin/bash
# xhs-ops-workflow 依赖检查与自动安装脚本

set -e

MCP_PORT=18060
MCP_URL="http://localhost:${MCP_PORT}"
CONTAINER_NAME="xiaohongshu-mcp"

# Skill 依赖列表
declare -A SKILL_DEPS=(
  ["baoyu-xhs-images"]="图片生成"
  ["tavily-search"]="热点搜索"
  ["xiaohongshu-mcp-skills"]="MCP 技能"
  ["baoyu-image-gen"]="图片生成后端"
)

echo "=== xhs-ops-workflow 依赖检查 ==="

# 0. 检查并安装依赖 skill
check_skill_deps() {
  echo ""
  echo "=== 检查依赖 Skill ==="
  
  local missing=()
  local skill_dir="/root/.openclaw/workspace/skills"
  local baoyu_dir="/root/.baoyu-skills"
  
  for skill in "${!SKILL_DEPS[@]}"; do
    local purpose="${SKILL_DEPS[$skill]}"
    
    # baoyu-image-gen 在不同的目录
    if [ "$skill" = "baoyu-image-gen" ]; then
      if [ -d "${baoyu_dir}/${skill}" ]; then
        echo "  ✅ ${skill} (${purpose})"
      else
        echo "  ❌ ${skill} (${purpose}) - 缺失"
        missing+=("$skill")
      fi
    else
      if [ -d "${skill_dir}/${skill}" ]; then
        echo "  ✅ ${skill} (${purpose})"
      else
        echo "  ❌ ${skill} (${purpose}) - 缺失"
        missing+=("$skill")
      fi
    fi
  done
  
  # 如果有缺失，尝试自动安装
  if [ ${#missing[@]} -gt 0 ]; then
    echo ""
    echo "📦 安装缺失的依赖 Skill..."
    
    for skill in "${missing[@]}"; do
      echo ""
      echo "  安装 ${skill}..."
      
      # 尝试 skillhub（国内优化）
      if command -v skillhub &> /dev/null; then
        if skillhub install "$skill" 2>/dev/null; then
          echo "  ✅ ${skill} 安装成功 (via skillhub)"
          continue
        fi
      fi
      
      # 回退到 clawhub
      if command -v clawhub &> /dev/null; then
        if clawhub install "$skill" 2>/dev/null; then
          echo "  ✅ ${skill} 安装成功 (via clawhub)"
          continue
        fi
      fi
      
      # 如果命令不存在，尝试 npx
      echo "  📥 尝试 npx 安装..."
      if npx -y clawhub install "$skill" 2>/dev/null; then
        echo "  ✅ ${skill} 安装成功 (via npx clawhub)"
      else
        echo "  ❌ ${skill} 安装失败，请手动安装:"
        echo "     clawhub install ${skill}"
      fi
    done
  fi
}

# 1. 检查服务是否已运行
check_service() {
  local health=$(curl -s "${MCP_URL}/health" 2>/dev/null)
  if echo "$health" | grep -q "healthy"; then
    local account=$(echo "$health" | jq -r '.data.account' 2>/dev/null || echo "unknown")
    echo "✅ MCP 服务运行中 (账号: $account)"
    return 0
  fi
  return 1
}

# 2. 检查 Docker 容器是否存在
check_container() {
  if docker ps -a --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
    return 0
  fi
  return 1
}

# 3. 启动已有容器
start_container() {
  echo "📦 启动已有容器..."
  docker start ${CONTAINER_NAME}
  sleep 5
  if check_service; then
    return 0
  fi
  return 1
}

# 4. 安装并启动服务
install_service() {
  echo "📥 安装 xiaohongshu-mcp 服务..."

  # 检查 Docker
  if ! command -v docker &> /dev/null; then
    echo "❌ Docker 未安装，请先安装 Docker"
    echo "   安装指南: https://docs.docker.com/get-docker/"
    return 1
  fi

  # 创建目录
  mkdir -p /tmp/xhs_data /tmp/xhs_images

  # 下载 docker-compose.yml
  echo "📄 下载配置文件..."
  curl -sL https://raw.githubusercontent.com/xpzouying/xiaohongshu-mcp/main/docker/docker-compose.yml -o /tmp/docker-compose-xhs.yml

  # 启动服务
  echo "🚀 启动 Docker 容器..."
  cd /tmp
  docker compose -f docker-compose-xhs.yml up -d

  # 等待服务启动
  echo "⏳ 等待服务启动（最长 60 秒）..."
  for i in {1..60}; do
    if curl -s "${MCP_URL}/health" 2>/dev/null | grep -q "healthy"; then
      echo "✅ 服务启动成功"
      return 0
    fi
    printf "."
    sleep 1
  done
  echo ""

  echo "❌ 服务启动超时，请检查日志："
  echo "   docker logs ${CONTAINER_NAME}"
  return 1
}

# 5. 配置 MCP 连接
configure_mcp() {
  echo "⚙️ 配置 MCP 连接..."

  # 检查 mcporter
  if command -v mcporter &> /dev/null; then
    mcporter config add xiaohongshu-mcp "${MCP_URL}/mcp" 2>/dev/null || true
    echo "✅ MCP 连接已配置"
  else
    echo "⚠️ mcporter 未安装，跳过 MCP 配置"
    echo "   服务地址: ${MCP_URL}/mcp"
  fi
}

# 6. 检查登录状态并获取二维码
check_login() {
  echo ""
  echo "=== 检查登录状态 ==="

  # 检查是否已登录
  local login_status=$(mcporter call --server xiaohongshu-mcp check_login_status --timeout 30000 2>/dev/null)

  if echo "$login_status" | grep -q "已登录"; then
    echo "✅ 已登录"
    return 0
  fi

  echo "⚠️ 未登录，需要扫码登录"
  echo ""
  echo "📱 获取登录二维码..."

  # 获取二维码
  local qr_result=$(mcporter call --server xiaohongshu-mcp get_login_qrcode --output json --timeout 30000 2>/dev/null)

  # 尝试提取 Base64 图片数据
  # MCP 返回格式可能是 content 数组，其中第二个元素是图片
  local base64_data=""

  # 方式1：从 JSON 中提取 data 字段
  base64_data=$(echo "$qr_result" | jq -r '.content[1].data' 2>/dev/null | head -1)

  # 方式2：如果上面失败，尝试其他格式
  if [ -z "$base64_data" ] || [ "$base64_data" = "null" ]; then
    # 尝试直接提取 data 字段
    base64_data=$(echo "$qr_result" | jq -r '.data' 2>/dev/null)
  fi

  # 方式3：从原始输出中 grep base64 数据
  if [ -z "$base64_data" ] || [ "$base64_data" = "null" ]; then
    # 获取原始输出并查找 base64 数据
    local raw_output=$(mcporter call --server xiaohongshu-mcp get_login_qrcode --timeout 30000 2>/dev/null)
    # 查找长 base64 字符串
    base64_data=$(echo "$raw_output" | grep -oE '[A-Za-z0-9+/]{100,}={0,2}' | head -1)
  fi

  if [ -n "$base64_data" ] && [ "$base64_data" != "null" ]; then
    # 解码保存二维码
    echo "$base64_data" | base64 -d > /tmp/xhs-qrcode.png 2>/dev/null

    if [ -f /tmp/xhs-qrcode.png ] && [ -s /tmp/xhs-qrcode.png ]; then
      echo "✅ 二维码已保存: /tmp/xhs-qrcode.png"
      echo ""
      echo "=== 扫码登录 ==="
      echo "请使用小红书 App 扫描二维码登录"
      echo ""
      echo "【QQ 发送方式】"
      echo "<qqimg>/tmp/xhs-qrcode.png</qqimg>"
      echo ""
      echo "【本地查看】"
      echo "  open /tmp/xhs-qrcode.png        # macOS"
      echo "  xdg-open /tmp/xhs-qrcode.png     # Linux"
    else
      echo "⚠️ 无法解析二维码图片"
      echo "请手动运行: mcporter call --server xiaohongshu-mcp get_login_qrcode"
    fi
  else
    echo "⚠️ 无法获取二维码数据"
    echo "请手动运行: mcporter call --server xiaohongshu-mcp get_login_qrcode"
  fi

  return 1
}

# 主流程
main() {
  # 0. 检查 skill 依赖
  check_skill_deps

  echo ""

  # 1. 检查服务
  if check_service; then
    # 服务已运行，检查登录状态
    check_login
    # 记录挂载信息
    echo ""
    echo "=== Docker 挂载信息 ==="
    docker inspect ${CONTAINER_NAME} --format='{{json .Mounts}}' 2>/dev/null | jq -r '.[] | "  \(.Source) → \(.Destination)"' 2>/dev/null || true
    exit 0
  fi

  echo "⚠️ MCP 服务未运行"

  # 尝试启动已有容器
  if check_container; then
    echo "📦 发现已有容器，尝试启动..."
    if start_container; then
      configure_mcp
      check_login
      exit 0
    fi
    echo "❌ 启动失败，尝试重新安装..."
    docker rm -f ${CONTAINER_NAME} 2>/dev/null || true
  fi

  # 安装新服务
  if install_service; then
    configure_mcp
    check_login

    # 显示挂载信息
    echo ""
    echo "=== Docker 挂载信息 ==="
    docker inspect ${CONTAINER_NAME} --format='{{json .Mounts}}' 2>/dev/null | jq -r '.[] | "  \(.Source) → \(.Destination)"' 2>/dev/null || true

    exit 0
  fi

  exit 1
}

main "$@"
