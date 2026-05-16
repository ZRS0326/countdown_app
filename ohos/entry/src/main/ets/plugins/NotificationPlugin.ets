import notificationManager from '@ohos.notificationManager';
import { MethodCall, MethodResult } from '@ohos/flutter_ohos';

export class NotificationPlugin {
  static readonly CHANNEL = "com.countdown.countdown_app/notification";

  static handleMethodCall(call: MethodCall, result: MethodResult): void {
    try {
      if (call.method === 'scheduleNotification') {
        const args = call.args as Record<string, string>;
        NotificationPlugin.scheduleNotification(
          args['title'] || '',
          args['body'] || '',
          args['id'] || '1'
        );
        result.success(null);
      } else if (call.method === 'cancelNotification') {
        const args = call.args as Record<string, string>;
        const id = parseInt(args['id'] || '0', 10);
        notificationManager.cancel(id);
        result.success(null);
      } else {
        result.notImplemented();
      }
    } catch (e) {
      result.error('NOTIFICATION_ERROR', String(e), null);
    }
  }

  private static scheduleNotification(title: string, body: string, idStr: string): void {
    const id = parseInt(idStr, 10) || 1;
    notificationManager.publish({
      id: id,
      content: {
        contentType: 0,
        normal: { title: title, text: body }
      }
    } as notificationManager.NotificationRequest);
  }
}
