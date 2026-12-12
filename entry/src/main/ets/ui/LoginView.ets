import { preferences } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { DemoAccount } from '../model/Types';
import { demoAccounts } from '../data/Seed';
import { AbilityContext } from '../domain/AbilityContext';
import { TravelEngine } from '../domain/Engine';
import { AppStore } from '../domain/Store';

@Component
export struct LoginView {
  @ObjectLink store: AppStore;
  @State account: string = '';
  @State password: string = '';
  @State remember: boolean = true;
  @State errorText: string = '';
  private accounts: DemoAccount[] = demoAccounts();

  aboutToAppear(): void {
    this.loadRemembered();
  }

  build() {
    Scroll() {
      Column() {
        Text('鸿蒙差旅')
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.primary'))
          .margin({ top: 36 })
        Text('华迈科技 · 出差审批与报销')
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
          .margin({ top: 8, bottom: 24 })
        TextInput({ text: this.account, placeholder: '工号或手机号' })
          .width('100%')
          .height(48)
          .backgroundColor($r('app.color.card_bg'))
          .onChange((value: string) => {
            this.account = value;
          })
        TextInput({ text: this.password, placeholder: '密码' })
          .type(InputType.Password)
          .width('100%')
          .height(48)
          .margin({ top: 12 })
          .backgroundColor($r('app.color.card_bg'))
          .onChange((value: string) => {
            this.password = value;
          })
        Row() {
          Checkbox()
            .select(this.remember)
            .selectedColor($r('app.color.primary'))
            .onChange((value: boolean) => {
              this.remember = value;
            })
          Text('记住账号')
            .fontSize(14)
            .fontColor($r('app.color.text_secondary'))
            .margin({ left: 8 })
        }
        .width('100%')
        .margin({ top: 12 })
        if (this.errorText.length > 0) {
          Text(this.errorText)
            .fontSize(13)
            .fontColor($r('app.color.danger'))
            .margin({ top: 8 })
            .width('100%')
        }
        Button('登录')
          .width('100%')
          .height(44)
          .margin({ top: 16 })
          .backgroundColor($r('app.color.primary'))
          .onClick(() => {
            this.submit();
          })
        Text('演示账号，点一行即可填入')
          .fontSize(13)
          .fontColor($r('app.color.text_secondary'))
          .margin({ top: 28, bottom: 8 })
          .width('100%')
        ForEach(this.accounts, (item: DemoAccount) => {
          this.accountCard(item);
        }, (item: DemoAccount) => item.staffNo)
      }
      .width('100%')
      .padding(24)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_bg'))
    .scrollBar(BarState.Off)
  }

  @Builder
  accountCard(item: DemoAccount) {
    Column() {
      Row() {
        Text(item.roleName)
          .fontSize(12)
          .fontColor($r('app.color.primary'))
          .backgroundColor($r('app.color.primary_soft'))
          .borderRadius(8)
          .padding({ left: 8, right: 8, top: 2, bottom: 2 })
        Text(item.name)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
          .margin({ left: 8 })
        Blank()
        Text(item.staffNo)
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
      }
      .width('100%')
      Text(`${item.department} · ${item.note}`)
        .fontSize(12)
        .fontColor($r('app.color.text_secondary'))
        .margin({ top: 6 })
      Text(`密码 ${item.password}`)
        .fontSize(12)
        .fontColor($r('app.color.text_primary'))
        .margin({ top: 4 })
    }
    .width('100%')
    .padding(12)
    .margin({ bottom: 10 })
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(12)
    .onClick(() => {
      this.account = item.staffNo;
      this.password = item.password;
      this.errorText = '';
    })
  }

  private submit(): void {
    const result = TravelEngine.login(this.store, this.account, this.password);
    if (!result.ok) {
      this.errorText = result.message;
      return;
    }
    this.errorText = '';
    this.persistAccount();
  }

  private loadRemembered(): void {
    const context = AbilityContext.context;
    if (context === null) {
      return;
    }
    try {
      const options: preferences.Options = { name: 'hm_travel' };
      const pref = preferences.getPreferencesSync(context, options);
      const value = pref.getSync('account', '');
      if (typeof value === 'string' && value.length > 0) {
        this.account = value;
        this.remember = true;
      }
    } catch (error) {
      hilog.error(0x0000, 'HMTravel', 'read account failed %{public}s', `${error}`);
    }
  }

  private persistAccount(): void {
    const context = AbilityContext.context;
    if (context === null) {
      return;
    }
    try {
      const options: preferences.Options = { name: 'hm_travel' };
      const pref = preferences.getPreferencesSync(context, options);
      pref.putSync('account', this.remember ? this.account.trim() : '');
      pref.flush();
    } catch (error) {
      hilog.error(0x0000, 'HMTravel', 'save account failed %{public}s', `${error}`);
    }
  }
}
