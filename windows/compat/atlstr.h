// Minimal conversions for flutter_secure_storage_windows' legacy reader.
// Use the Windows ANSI code page, as ATL does by default.
#pragma once
#include <windows.h>
#include <stdexcept>
#include <vector>

class CA2W {
  std::vector<wchar_t> text;

 public:
  wchar_t* m_psz;
  explicit CA2W(const char* input) {
    const int size = MultiByteToWideChar(CP_ACP, 0, input, -1, nullptr, 0);
    text.resize(size);
    m_psz = text.data();
    if (!size || !MultiByteToWideChar(CP_ACP, 0, input, -1, m_psz, size))
      throw std::runtime_error("String conversion failed");
  }
  CA2W(const CA2W&) = delete;
  CA2W& operator=(const CA2W&) = delete;
  operator const wchar_t*() const { return m_psz; }
};

class CW2A {
  std::vector<char> text;

 public:
  explicit CW2A(const wchar_t* input) {
    const int size = WideCharToMultiByte(CP_ACP, 0, input, -1, nullptr, 0, nullptr, nullptr);
    text.resize(size);
    if (!size || !WideCharToMultiByte(CP_ACP, 0, input, -1, text.data(), size, nullptr, nullptr))
      throw std::runtime_error("String conversion failed");
  }
  operator const char*() const { return text.data(); }
};
