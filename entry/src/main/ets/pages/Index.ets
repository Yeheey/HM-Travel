import { AppStore } from '../domain/Store';
import { LoginView } from '../ui/LoginView';
import { ShellView } from '../ui/ShellView';

@Entry
@Component
struct Index {
  @State store: AppStore = AppStore.shared;

  build() {
    Column() {
      if (this.store.userId.length === 0) {
        LoginView({ store: this.store })
      } else {
        ShellView({ store: this.store })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_bg'))
    .onAreaChange((_old: Area, neu: Area) => {
      if (typeof neu.width === 'number') {
        this.store.applyWindow(neu.width);
      }
    })
  }
}
