#include "media_control_plugin.h"
#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>
#include <flutter/standard_method_codec.h>
#include <windows.h>
#include <mmsystem.h>
#include <endpointvolume.h>
#include <mmdeviceapi.h>
#include <audiopolicy.h>
#include <memory>
#include <map>
#include <string>

#pragma comment(lib, "winmm.lib")
#pragma comment(lib, "ole32.lib")

namespace media_control_plugin {

class MediaControlPlugin : public flutter::Plugin {
 public:
  static void RegisterWithRegistrar(flutter::PluginRegistrarWindows* registrar);

  MediaControlPlugin(flutter::PluginRegistrarWindows* registrar);

  virtual ~MediaControlPlugin();

  // Disallow copy and assign.
  MediaControlPlugin(const MediaControlPlugin&) = delete;
  MediaControlPlugin& operator=(const MediaControlPlugin&) = delete;

 private:
  // Called when a method is called on this plugin's channel from Dart.
  void HandleMethodCall(
      const flutter::MethodCall<flutter::EncodableValue>& method_call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);

  // Initialize Windows audio system
  void Initialize(const flutter::EncodableMap* arguments = nullptr);
  void Dispose();
  
  // Media control methods
  void Play();
  void Pause();
  void Stop();
  void Next();
  void Previous();
  void SetVolume(double volume);
  void Seek(int64_t position_ms);
  void LoadTrack(const flutter::EncodableMap& track_data);
  
  // Audio system management
  void SetupAudioSession();
  void UpdateMediaState();
  void SendMediaStateUpdate();
  void SendPlatformError(const std::string& code, const std::string& message);
  
  // Windows-specific audio handling
  HRESULT InitializeAudioEndpoint();
  void CleanupAudioEndpoint();
  double GetSystemVolume();
  void SetSystemVolume(double volume);

  flutter::PluginRegistrarWindows* registrar_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
  
  // Audio state
  std::string playback_state_ = "stopped";
  double volume_ = 0.5;
  int64_t position_ms_ = 0;
  int64_t duration_ms_ = 0;
  flutter::EncodableMap current_track_;
  
  // Windows audio interfaces
  IMMDeviceEnumerator* device_enumerator_ = nullptr;
  IMMDevice* audio_device_ = nullptr;
  IAudioEndpointVolume* endpoint_volume_ = nullptr;
  
  // Timer for position updates
  UINT_PTR position_timer_ = 0;
};

// Static method to register the plugin
void MediaControlPlugin::RegisterWithRegistrar(
    flutter::PluginRegistrarWindows* registrar) {
  auto channel =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          registrar->messenger(), "com.mysphere/media_control",
          &flutter::StandardMethodCodec::GetInstance());

  auto plugin = std::make_unique<MediaControlPlugin>(registrar);

  channel->SetMethodCallHandler(
      [plugin_pointer = plugin.get()](const auto& call, auto result) {
        plugin_pointer->HandleMethodCall(call, std::move(result));
      });

  registrar->AddPlugin(std::move(plugin));
}

MediaControlPlugin::MediaControlPlugin(flutter::PluginRegistrarWindows* registrar)
    : registrar_(registrar) {
  channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      registrar->messenger(), "com.mysphere/media_control",
      &flutter::StandardMethodCodec::GetInstance());
      
  Initialize();
}

MediaControlPlugin::~MediaControlPlugin() {
  if (position_timer_) {
    KillTimer(nullptr, position_timer_);
  }
  CleanupAudioEndpoint();
}

void MediaControlPlugin::Initialize(const flutter::EncodableMap* arguments) {
  SetupAudioSession();
  volume_ = GetSystemVolume();
  
  // Log platform information
  if (arguments) {
    auto platform_it = arguments->find(flutter::EncodableValue("platform"));
    auto capabilities_it = arguments->find(flutter::EncodableValue("capabilities"));
    
    if (platform_it != arguments->end()) {
      if (const auto* platform = std::get_if<std::string>(&platform_it->second)) {
        OutputDebugStringA(("Initializing Windows media control for platform: " + *platform + "\n").c_str());
      }
    }
  }
  
  SendMediaStateUpdate();
}

void MediaControlPlugin::Dispose() {
  if (position_timer_) {
    KillTimer(nullptr, position_timer_);
    position_timer_ = 0;
  }
  CleanupAudioEndpoint();
  OutputDebugStringA("Windows media control disposed\n");
}

void MediaControlPlugin::SendPlatformError(const std::string& code, const std::string& message) {
  flutter::EncodableMap error_data;
  error_data[flutter::EncodableValue("code")] = flutter::EncodableValue(code);
  error_data[flutter::EncodableValue("error")] = flutter::EncodableValue(message);
  error_data[flutter::EncodableValue("platform")] = flutter::EncodableValue("windows");
  
  channel_->InvokeMethod("onPlatformError", 
                        std::make_unique<flutter::EncodableValue>(error_data));
}

void MediaControlPlugin::SetupAudioSession() {
  HRESULT hr = CoInitialize(nullptr);
  if (SUCCEEDED(hr)) {
    InitializeAudioEndpoint();
  }
}

HRESULT MediaControlPlugin::InitializeAudioEndpoint() {
  HRESULT hr = CoCreateInstance(
      __uuidof(MMDeviceEnumerator), nullptr, CLSCTX_ALL,
      __uuidof(IMMDeviceEnumerator), (void**)&device_enumerator_);
      
  if (SUCCEEDED(hr)) {
    hr = device_enumerator_->GetDefaultAudioEndpoint(
        eRender, eConsole, &audio_device_);
  }
  
  if (SUCCEEDED(hr)) {
    hr = audio_device_->Activate(
        __uuidof(IAudioEndpointVolume), CLSCTX_ALL, nullptr,
        (void**)&endpoint_volume_);
  }
  
  return hr;
}

void MediaControlPlugin::CleanupAudioEndpoint() {
  if (endpoint_volume_) {
    endpoint_volume_->Release();
    endpoint_volume_ = nullptr;
  }
  if (audio_device_) {
    audio_device_->Release();
    audio_device_ = nullptr;
  }
  if (device_enumerator_) {
    device_enumerator_->Release();
    device_enumerator_ = nullptr;
  }
  CoUninitialize();
}

double MediaControlPlugin::GetSystemVolume() {
  if (!endpoint_volume_) return 0.5;
  
  float volume = 0.0f;
  HRESULT hr = endpoint_volume_->GetMasterScalarVolume(&volume);
  return SUCCEEDED(hr) ? static_cast<double>(volume) : 0.5;
}

void MediaControlPlugin::SetSystemVolume(double volume) {
  if (!endpoint_volume_) return;
  
  float vol = static_cast<float>(std::max(0.0, std::min(1.0, volume)));
  endpoint_volume_->SetMasterScalarVolume(vol, nullptr);
}

void MediaControlPlugin::HandleMethodCall(
    const flutter::MethodCall<flutter::EncodableValue>& method_call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  
  const std::string& method_name = method_call.method_name();
  
  if (method_name == "initialize") {
    const auto* arguments = std::get_if<flutter::EncodableMap>(method_call.arguments());
    Initialize(arguments);
    
    // Return platform capabilities
    flutter::EncodableMap capabilities;
    capabilities[flutter::EncodableValue("supportsRemoteControl")] = flutter::EncodableValue(false);
    capabilities[flutter::EncodableValue("supportsSystemVolumeControl")] = flutter::EncodableValue(true);
    capabilities[flutter::EncodableValue("supportsMediaSession")] = flutter::EncodableValue(false);
    capabilities[flutter::EncodableValue("supportsNotificationControls")] = flutter::EncodableValue(false);
    capabilities[flutter::EncodableValue("framework")] = flutter::EncodableValue("Win32");
    capabilities[flutter::EncodableValue("version")] = flutter::EncodableValue("1.0.0");
    
    result->Success(flutter::EncodableValue(capabilities));
  } else if (method_name == "play") {
    Play();
    result->Success();
  } else if (method_name == "pause") {
    Pause();
    result->Success();
  } else if (method_name == "stop") {
    Stop();
    result->Success();
  } else if (method_name == "next") {
    Next();
    result->Success();
  } else if (method_name == "previous") {
    Previous();
    result->Success();
  } else if (method_name == "setVolume") {
    const auto* arguments = std::get_if<flutter::EncodableMap>(method_call.arguments());
    if (arguments) {
      auto volume_it = arguments->find(flutter::EncodableValue("volume"));
      if (volume_it != arguments->end()) {
        if (const auto* volume = std::get_if<double>(&volume_it->second)) {
          SetVolume(*volume);
        }
      }
    }
    result->Success();
  } else if (method_name == "seek") {
    const auto* arguments = std::get_if<flutter::EncodableMap>(method_call.arguments());
    if (arguments) {
      auto position_it = arguments->find(flutter::EncodableValue("position"));
      if (position_it != arguments->end()) {
        if (const auto* position = std::get_if<int64_t>(&position_it->second)) {
          Seek(*position);
        }
      }
    }
    result->Success();
  } else if (method_name == "loadTrack") {
    const auto* arguments = std::get_if<flutter::EncodableMap>(method_call.arguments());
    if (arguments) {
      LoadTrack(*arguments);
      result->Success();
    } else {
      result->Error("INVALID_ARGUMENTS", "Invalid track data");
    }
  } else if (method_name == "getPlatformInfo") {
    flutter::EncodableMap info;
    info[flutter::EncodableValue("platform")] = flutter::EncodableValue("windows");
    info[flutter::EncodableValue("framework")] = flutter::EncodableValue("Win32");
    info[flutter::EncodableValue("version")] = flutter::EncodableValue("1.0.0");
    result->Success(flutter::EncodableValue(info));
  } else if (method_name == "dispose") {
    Dispose();
    result->Success();
  } else {
    result->NotImplemented();
  }
}

void MediaControlPlugin::Play() {
  // For Windows, we'll use a simple approach with PlaySound for now
  // In a full implementation, this would use DirectShow or Media Foundation
  playback_state_ = "playing";
  
  // Start position timer
  if (!position_timer_) {
    position_timer_ = SetTimer(nullptr, 0, 100, [](HWND, UINT, UINT_PTR, DWORD) {
      // Timer callback would update position
    });
  }
  
  SendMediaStateUpdate();
}

void MediaControlPlugin::Pause() {
  playback_state_ = "paused";
  
  if (position_timer_) {
    KillTimer(nullptr, position_timer_);
    position_timer_ = 0;
  }
  
  SendMediaStateUpdate();
}

void MediaControlPlugin::Stop() {
  playback_state_ = "stopped";
  position_ms_ = 0;
  
  if (position_timer_) {
    KillTimer(nullptr, position_timer_);
    position_timer_ = 0;
  }
  
  SendMediaStateUpdate();
}

void MediaControlPlugin::Next() {
  // For now, just stop current track
  Stop();
}

void MediaControlPlugin::Previous() {
  // For now, just restart current track
  position_ms_ = 0;
  SendMediaStateUpdate();
}

void MediaControlPlugin::SetVolume(double volume) {
  volume_ = std::max(0.0, std::min(1.0, volume));
  SetSystemVolume(volume_);
  SendMediaStateUpdate();
}

void MediaControlPlugin::Seek(int64_t position_ms) {
  position_ms_ = std::max(0LL, std::min(position_ms, duration_ms_));
  SendMediaStateUpdate();
}

void MediaControlPlugin::LoadTrack(const flutter::EncodableMap& track_data) {
  current_track_ = track_data;
  
  // Extract duration if available
  auto duration_it = track_data.find(flutter::EncodableValue("duration"));
  if (duration_it != track_data.end()) {
    if (const auto* duration = std::get_if<int64_t>(&duration_it->second)) {
      duration_ms_ = *duration;
    }
  }
  
  position_ms_ = 0;
  playback_state_ = "stopped";
  SendMediaStateUpdate();
}

void MediaControlPlugin::SendMediaStateUpdate() {
  flutter::EncodableMap state;
  state[flutter::EncodableValue("playbackState")] = flutter::EncodableValue(playback_state_);
  state[flutter::EncodableValue("volume")] = flutter::EncodableValue(volume_);
  state[flutter::EncodableValue("position")] = flutter::EncodableValue(position_ms_);
  state[flutter::EncodableValue("duration")] = flutter::EncodableValue(duration_ms_);
  state[flutter::EncodableValue("isShuffleEnabled")] = flutter::EncodableValue(false);
  state[flutter::EncodableValue("isRepeatEnabled")] = flutter::EncodableValue(false);
  state[flutter::EncodableValue("currentTrack")] = flutter::EncodableValue(current_track_);
  
  channel_->InvokeMethod("onMediaStateChanged", 
                        std::make_unique<flutter::EncodableValue>(state));
}

}  // namespace media_control_plugin

void MediaControlPluginRegisterWithRegistrar(
    FlutterDesktopPluginRegistrarRef registrar) {
  media_control_plugin::MediaControlPlugin::RegisterWithRegistrar(
      flutter::PluginRegistrarManager::GetInstance()
          ->GetRegistrar<flutter::PluginRegistrarWindows>(registrar));
}