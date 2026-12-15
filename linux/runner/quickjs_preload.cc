










































#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif

#include "quickjs_preload.h"

#include <dlfcn.h>
#include <unistd.h>

#include <cstdarg>
#include <cstdio>
#include <string>

namespace quickjs_preload {
namespace {


constexpr const char* kLibName = "libquickjs_c_bridge_plugin.so";



std::string BundleLibDir() {
  char exe_path[4096];
  const ssize_t len = ::readlink("/proc/self/exe", exe_path, sizeof(exe_path) - 1);
  if (len <= 0) {
    return {};
  }
  exe_path[len] = '\0';
  std::string path(exe_path);
  const size_t slash = path.find_last_of('/');
  if (slash == std::string::npos) {
    return {};
  }
  return path.substr(0, slash) + "/lib/";
}

void Log(const char* fmt, ...) {
  va_list args;
  va_start(args, fmt);
  std::fputs("[quickjs_preload] ", stderr);
  std::vfprintf(stderr, fmt, args);
  std::fputc('\n', stderr);
  va_end(args);
}

}  

void EnsurePreloaded() {
  const std::string lib_dir = BundleLibDir();
  if (lib_dir.empty()) {
    Log("无法定位可执行文件目录，跳过预加载");
    return;
  }

  const std::string abs_path = lib_dir + kLibName;

  
  
  
  void* handle = ::dlopen(abs_path.c_str(), RTLD_NOW | RTLD_LOCAL | RTLD_DEEPBIND);
  if (handle != nullptr) {
    Log("已预加载 %s（RTLD_DEEPBIND），避开 muJS 的 js_malloc 冲突", abs_path.c_str());
    return;
  }

  
  
  const char* first_error = ::dlerror();
  Log("DEEPBIND 预加载失败: %s", first_error != nullptr ? first_error : "unknown");

  handle = ::dlopen(abs_path.c_str(), RTLD_NOW | RTLD_GLOBAL);
  if (handle != nullptr) {
    Log("已退回普通方式预加载 %s", abs_path.c_str());
    return;
  }

  
  Log("预加载 %s 失败，抖音弹幕将不可用: %s",
      abs_path.c_str(),
      ::dlerror() != nullptr ? ::dlerror() : "unknown");
}

}  
