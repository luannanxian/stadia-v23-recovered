# Stock 固件音频链路分析

> 对原厂 `bruce_pvt_a_prod_signed.bin` 的静态分析笔记，不是厂商上游文档或原稿。
> 分析对象 SHA-256：`466ddd2dbcd8d1a66e2826f25849a6e5e45d9bb7e696e3fe0d500af56a5507a3`。

## 1. 硬件与模块

Stock 音频不是用 GPIO/PWM 蜂鸣，而是完整的 codec + DMA 音频链路：

- **WM8904** 音频 codec，I2C 0x1A，位于 `LPI2C1 @ 0x403F0000`；源码单位字符串 `sound_codec_wm8904.cc`。
- **TS3A227E** 3.5 mm 耳机/麦克风附件检测开关，I2C 0x3B，同一条 LPI2C1；字符串 `headphone_state_machine.cc`、`Detected headset with microphone.`、`Detected headset without microphone.`。
- **SAI1** `@0x40384000` 为到 WM8904 的数字音频接口；初始化数据里出现 `sai1`、`line_out_dma`、`mic_in_dma`、`dma_mux`、`i2c1`、`i2c2`、`adc1`、`adc2` 等资源名。
- 跟音频相关的源码单位还包括：`audio_states.cc`、`audio_player.cc`、`audio_tasks.cc`、`usb_device_audio.cc`、`usb_host_audio.cc`、`usb_audio_send.cc`、`usb_audio_receive.cc`、`synapse_audio_processor.cc`。

引脚/总线细节可对照 [hardware-pinout.md](https://github.com/gomezluisj/stadia-controller-re/blob/94a19710032d820ab80d636a974c0f32e98e25d9/docs/hardware-pinout.md)（该参考记录硬件验证；本笔记的模块名与代码事实来自 Stock 镜像）。

## 2. WM8904 codec 初始化

- `0x6006b630` 读取 codec chip ID，与 `0x8904` 比较；成功打印 `WM8904 Available`。
- 失败路径包括 `Failed to communicate with WM8904`、`I2C device is not a WM8094 device`。
- `0x6006b528` 根据参数 0/1/2 选择三套初始化序列，`0x6006b4dc` 逐条执行序列项（寄存器写、延时、错误检查）。
- 有 `Sound codec powering on` / `Sound codec powering off` / `Failed to power off sound codec.` 等日志。

## 3. 播放方向

```text
USB host ISO OUT
  → usb_device_audio.cc / usb_audio_receive.cc
  → audio_states.cc（选择音源）
  → audio_player.cc
  → line_out_dma
  → SAI1 TX
  → WM8904 DAC / headphone amp
  → 3.5 mm jack
```

代码线索：

- `usb_device_audio.cc`：`Headphone playback enabling`、`Microphone enabling`、`Unknown alternate interface setting for audio`。
- `audio_player.cc`：`Audio player starting`、`Audio player stopping`、`Failed to update audio source`。
- `usb_audio_receive.cc`：`USB audio receive buffer underrun (...)`、`USB Audio discontinuity linear interpolation`、feedback 发送失败日志。
- `audio_states.cc` 在 `NoAudio`、`Jack`、`UsbGamepadAudio` 等状态间切换，并使用 `JackHeadphonesAttached`、`UsbHeadphonesAttached`、`UsbRequestAudioOn` 等事件名。
- 音量路径日志：`Speaker volume:`、`Mic volume`、`Failed to get sound codec volume range`。

## 4. 麦克风方向

```text
3.5 mm mic
  → WM8904 ADC / mic preamp
  → SAI1 RX
  → mic_in_dma
  → usb_audio_send.cc
  → USB Audio IN endpoint
  → host
```

WM8904 配置字符串包含：

- `Enabling differential microphone (headset) - left channel`
- `Enabling digital microphone - right channel`
- `Disabling all microphone input`

这说明支持模拟耳机麦的差分输入，也有数字麦克风输入路径。`headphone_state_machine.cc` 与 `audio_states.cc` 还有 `JackMicAttached`、`UsbMicAttached`、`UsbMicDetached` 等事件。

## 5. USB Audio / 音频处理

- `usb_audio_receive.cc` 有 USB feedback 和样本率不连续处理；
- `usb_host_audio.cc` 有 `SetSamplingFreq`、`Unable to set sampling frequency` 等路径；
- `synapse_audio_processor.cc` 是可选的音频处理/AEC；缺失时日志为 `Missing Synapse audio processing module. Audio processing bypassed`；
- `audio_states.cc` 还有 `Failed to setup audio paths and aec`。

## 6. 限制

- 以上是静态代码调用和资源字符串的对应关系，不是实测总线抓包。
- SAI1 的完整寄存器初始化、WM8904 的具体采样率/时钟配置、USB ISO 缓冲区和 DMA 描述符的逐项对应尚未完全展开。
- `adc1` / `adc2` 在初始化资源表中出现，但其最终用途没有逐一确认。

## 7. Evidence 索引

- `ev_9ecdb838bb8a34fce70793dd6c74985d9c6b46b820065b5b47ef8eda6924a848`（WM8904 初始化序列执行）
- `ev_71b063981126a12ff4f38322c15aca6c7b06939e34db231c0b8cd8f0cdc566b9`（音频初始化与资源登记）
- `ev_3701e49657982609b5784daf910dceb991798b9acb04b0093e8f1e693c30804c`（Audio Player 启动）
- `ev_9550088a41a0dc19a79a9caa9738e0a9f4df6d0ccf2b2ee31d537f156aaf24a6`（`pattern_player.cc` 字符串定位，与 LED 笔记共享）
