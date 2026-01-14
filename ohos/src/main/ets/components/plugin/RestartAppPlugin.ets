/*
 * Copyright (c) 2024 Huawei Device Co., Ltd.
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

import {
  FlutterPlugin,
  FlutterPluginBinding,
  MethodCall,
  MethodCallHandler,
  MethodChannel,
  MethodResult,
} from '@ohos/flutter_ohos';
import { appRecovery } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'RestartAppPlugin';
const DOMAIN_NUMBER: number = 0xFF00;

/**
 * RestartAppPlugin - HarmonyOS 平台的应用重启插件
 *
 * 该插件提供应用重启功能，使用 HarmonyOS 的 appRecovery.restartApp() API
 * 实现完整的应用重启流程。
 *
 * 功能特性：
 * - 使用原生 API 实现完整的应用进程重启
 * - 自动重新拉起前台 UIAbility
 * - 支持通过 Flutter MethodChannel 调用
 *
 * 使用限制：
 * - 两次重启间隔应大于一分钟
 * - 一分钟内重复调用只会退出应用，不会重启
 */
export default class RestartAppPlugin implements FlutterPlugin, MethodCallHandler {
  private channel: MethodChannel | null = null;

  constructor() {
  }

  /**
   * 获取插件的唯一标识符
   * @returns 插件的唯一类名
   */
  getUniqueClassName(): string {
    return "RestartAppPlugin"
  }

  /**
   * 插件附加到 Flutter 引擎时的回调
   *
   * 在此方法中：
   * 1. 创建与 Dart 端通信的 MethodChannel
   * 2. 注册方法调用处理器
   * 3. 启用应用恢复功能
   *
   * @param binding Flutter 插件绑定对象，提供访问 Flutter 引擎的能力
   */
  onAttachedToEngine(binding: FlutterPluginBinding): void {
    // 创建 MethodChannel，通道名称 'restart' 必须与 Dart 端一致
    this.channel = new MethodChannel(binding.getBinaryMessenger(), "restart");
    this.channel.setMethodCallHandler(this);

    // 启用应用恢复功能（关键：如果不启用，restartApp() 将不会生效）
    try {
      appRecovery.enableAppRecovery(
        appRecovery.RestartFlag.ALWAYS_RESTART,
        appRecovery.SaveOccasionFlag.SAVE_WHEN_ERROR,
        appRecovery.SaveModeFlag.SAVE_WITH_FILE
      );
      hilog.info(DOMAIN_NUMBER, TAG, 'RestartAppPlugin attached successfully with app recovery enabled');
    } catch (error) {
      hilog.error(DOMAIN_NUMBER, TAG, `Failed to enable app recovery: ${error}`);
    }
  }

  /**
   * 插件从 Flutter 引擎分离时的回调
   *
   * 在此方法中清理资源：
   * 1. 移除方法调用处理器
   * 2. 释放 MethodChannel 引用
   *
   * @param binding Flutter 插件绑定对象
   */
  onDetachedFromEngine(binding: FlutterPluginBinding): void {
    if (this.channel != null) {
      this.channel.setMethodCallHandler(null);
      this.channel = null;
    }
  }

  /**
   * 处理来自 Dart 端的方法调用
   *
   * 该方法是 MethodCallHandler 接口的实现，用于接收并处理
   * Flutter 通过 MethodChannel 发送的方法调用请求。
   *
   * @param call 方法调用对象，包含方法名和参数
   * @param result 结果回调对象，用于向 Dart 端返回执行结果
   */
  onMethodCall(call: MethodCall, result: MethodResult): void {
    // 根据方法名分发处理
    if (call.method == "restartApp") {
      // 处理重启应用请求
      this.restartApp(result);
    } else {
      // 未实现的方法，返回 notImplemented
      result.notImplemented();
    }
  }

  /**
   * 重启应用的核心实现
   *
   * 使用 HarmonyOS 的 appRecovery.restartApp() API 来执行应用重启。
   *
   * 工作流程：
   * 1. 调用 appRecovery.restartApp() 杀死当前应用进程
   * 2. 系统自动重新拉起前台的 UIAbility
   * 3. 应用以 APP_RECOVERY 启动原因重新启动
   *
   * 重要说明：
   * - 这是一个真正的应用进程重启，不是简单的页面刷新
   * - 重启间隔限制：两次调用间隔需大于 60 秒
   * - 如果间隔小于 60 秒，应用只会退出而不会重启
   * - 重启后的 UIAbility 会收到 APP_RECOVERY 启动原因
   *
   * @param result 方法结果回调，用于返回执行状态
   */
  private restartApp(result: MethodResult): void {
    try {
      // 调用 HarmonyOS 原生 API 重启应用
      // 该方法会：
      // 1. 终止当前应用进程
      // 2. 触发系统重新启动前台 UIAbility
      appRecovery.restartApp();

      // 返回成功结果给 Dart 端
      // 注意：由于应用即将重启，这个返回可能无法被 Dart 端接收
      result.success('ok');
    } catch (error) {
      // 错误处理：捕获并记录任何异常
      const errorMsg = `Failed to restart app: ${error}`;
      hilog.error(DOMAIN_NUMBER, TAG, errorMsg);

      // 返回错误信息给 Dart 端
      result.error('RESTART_FAILED', errorMsg, null);
    }
  }
}
