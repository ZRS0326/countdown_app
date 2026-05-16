
import { FlutterAbility, FlutterEngine, MethodChannel, MethodCall, MethodResult } from '@ohos/flutter_ohos';
import { GeneratedPluginRegistrant } from '../plugins/GeneratedPluginRegistrant';
import { NotificationPlugin } from '../plugins/NotificationPlugin';

export default class EntryAbility extends FlutterAbility {
  configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    GeneratedPluginRegistrant.registerWith(flutterEngine)

    const channel = new MethodChannel(
      flutterEngine.getDartExecutor().getBinaryMessenger(),
      NotificationPlugin.CHANNEL
    )
    channel.setMethodCallHandler({
      onMethodCall: (call: MethodCall, result: MethodResult) => {
        NotificationPlugin.handleMethodCall(call, result)
      }
    })
  }
}
