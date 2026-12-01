// SPDX-License-Identifier: Apache-2.0

#include <string>

#include <unistd.h>

#include <android-base/file.h>
#include <android-base/logging.h>
#include <android/hardware/vibrator/1.2/IVibrator.h>
#include <hidl/HidlTransportSupport.h>

namespace {

using android::hardware::Return;
using android::hardware::vibrator::V1_0::EffectStrength;
using android::hardware::vibrator::V1_0::Status;
using android::hardware::vibrator::V1_2::IVibrator;

// munch binds the Awinic AW86927 haptic driver as "awinic_haptic" on i2c-3 at
// address 0x5a (dmesg: .../i2c-3/3-005a/input/input3). Keep the other buses the
// stock device tree used so a kernel swap cannot silently disable vibration.
constexpr const char* kHapticDirs[] = {
        "/sys/bus/i2c/drivers/awinic_haptic/3-005a/",
        "/sys/bus/i2c/drivers/awinic_haptic/2-005a/",
        "/sys/bus/i2c/drivers/awinic_haptic/0-005a/",
        "/sys/bus/i2c/drivers/awinic_haptic/5-005a/",
};

constexpr uint32_t kMaxDurationMs = 10000;

const std::string& HapticDir() {
    static const std::string dir = [] {
        for (const char* candidate : kHapticDirs) {
            if (access((std::string(candidate) + "activate").c_str(), F_OK) == 0) {
                LOG(INFO) << "Using awinic haptic sysfs at " << candidate;
                return std::string(candidate);
            }
        }
        LOG(ERROR) << "No awinic_haptic sysfs node found, vibration will not work";
        return std::string(kHapticDirs[0]);
    }();
    return dir;
}

bool WriteAttribute(const char* name, const std::string& value) {
    const std::string path = HapticDir() + name;
    if (android::base::WriteStringToFile(value, path)) {
        return true;
    }
    PLOG(ERROR) << "Failed to write " << path;
    return false;
}

class Vibrator final : public IVibrator {
  public:
    Return<Status> on(uint32_t timeout_ms) override {
        if (timeout_ms == 0) {
            return off();
        }
        if (timeout_ms > kMaxDurationMs) {
            return Status::BAD_VALUE;
        }
        // The driver latches the duration when 'activate' is written, so the
        // order matters. Same sequence the stock vibrator HAL uses.
        if (!WriteAttribute("duration", std::to_string(timeout_ms))) {
            return Status::UNKNOWN_ERROR;
        }
        return WriteAttribute("activate", "1") ? Status::OK : Status::UNKNOWN_ERROR;
    }

    Return<Status> off() override {
        return WriteAttribute("activate", "0") ? Status::OK : Status::UNKNOWN_ERROR;
    }

    Return<bool> supportsAmplitudeControl() override { return false; }
    Return<Status> setAmplitude(uint8_t) override { return Status::UNSUPPORTED_OPERATION; }

    Return<void> perform(android::hardware::vibrator::V1_0::Effect, EffectStrength,
                         perform_cb callback) override {
        callback(Status::UNSUPPORTED_OPERATION, 0);
        return {};
    }

    Return<void> perform_1_1(android::hardware::vibrator::V1_1::Effect_1_1, EffectStrength,
                             perform_1_1_cb callback) override {
        callback(Status::UNSUPPORTED_OPERATION, 0);
        return {};
    }

    Return<void> perform_1_2(android::hardware::vibrator::V1_2::Effect, EffectStrength,
                             perform_1_2_cb callback) override {
        callback(Status::UNSUPPORTED_OPERATION, 0);
        return {};
    }
};

}  // namespace

int main() {
    // Continuous (waveform) mode. Done once at startup and tolerated to fail:
    // not every vendor kernel exposes activate_mode, and a per-vibration
    // failure there used to abort the whole write sequence.
    if (access((HapticDir() + "activate_mode").c_str(), F_OK) == 0) {
        WriteAttribute("activate_mode", "1");
    }

    android::hardware::configureRpcThreadpool(1, true);
    android::sp<Vibrator> service = new Vibrator();
    if (service->registerAsService() != android::OK) {
        LOG(ERROR) << "Failed to register recovery vibrator";
        return 1;
    }
    android::hardware::joinRpcThreadpool();
    return 1;
}
