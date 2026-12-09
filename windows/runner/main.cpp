#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <algorithm>

#include "flutter_window.h"
#include "utils.h"

namespace {

constexpr int kInitialWindowWidth = 1360;
constexpr int kInitialWindowHeight = 840;

Win32Window::Point ComputeCenteredOrigin(int width, int height) {
  RECT work_area{0, 0, 1920, 1080};
  ::SystemParametersInfo(SPI_GETWORKAREA, 0, &work_area, 0);

  const POINT anchor = {work_area.left, work_area.top};
  HMONITOR monitor = ::MonitorFromPoint(anchor, MONITOR_DEFAULTTOPRIMARY);
  UINT dpi = monitor ? ::FlutterDesktopGetDpiForMonitor(monitor) : 96;
  const double scale = dpi / 96.0;

  const int logical_left = static_cast<int>(work_area.left / scale);
  const int logical_top = static_cast<int>(work_area.top / scale);
  const int logical_width =
      static_cast<int>((work_area.right - work_area.left) / scale);
  const int logical_height =
      static_cast<int>((work_area.bottom - work_area.top) / scale);

  const int origin_x = std::max(
      0, logical_left + (logical_width - width) / 2);
  const int origin_y = std::max(
      0, logical_top + (logical_height - height) / 2);
  return Win32Window::Point(static_cast<unsigned int>(origin_x),
                            static_cast<unsigned int>(origin_y));
}

}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  const Win32Window::Point origin =
      ComputeCenteredOrigin(kInitialWindowWidth, kInitialWindowHeight);
  const Win32Window::Size size(kInitialWindowWidth, kInitialWindowHeight);
  if (!window.Create(L"Экономическая лаборатория", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
