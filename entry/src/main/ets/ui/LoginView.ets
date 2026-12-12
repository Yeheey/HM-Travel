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
        GridRow({
          columns: 12,
          gutter: { x: 24, y: 16 },
          breakpoints: { value: ['320vp', '600vp', '840vp'] }
        }) {
          GridCol({ span: { xs: 12, sm: 12, md: 6, lg: 6 } }) {
            Column() {
              Text('鸿蒙差旅')
                .fontSize(28)
                .fontWeight(FontWeight.Bold)
                .fontColor($r('app.color.primary'))
                .width('100%')
              Text('Demo科技 · 出差审批与报销')
                .fontSize(14)
                .fontColor($r('app.color.text_secondary'))
                .margin({ top: 8, bottom: 24 })
                .width('100%')
              TextInput({ text: this.account, placeholder: '工号或手机号' })
                .width('100%')
                .height(44)
                .fontSize(15)
                .borderRadius(12)
                .backgroundColor($r('app.color.card_bg'))
                .padding({ left: 12, right: 12 })
                .onChange((value: string) => {
                  this.account = value;
                })
              TextInput({ text: this.password, placeholder: '密码' })
                .type(InputType.Password)
                .width('100%')
                .margin({ top: 12 })
                .height(44)
                .fontSize(15)
                .borderRadius(12)
                .backgroundColor($r('app.color.card_bg'))
                .padding({ left: 12, right: 12 })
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
              .height(40)
              .margin({ top: 8 })
              if (this.errorText.length > 0) {
                Text(this.errorText)
                  .fontSize(13)
                  .fontColor($r('app.color.danger'))
                  .margin({ top: 8 })
                  .width('100%')
              }
              Button('登录')
                .width('100%')
                .margin({ top: 16 })
                .height(44)
                .fontSize(16)
                .borderRadius(22)
                .backgroundColor($r('app.color.primary'))
                .onClick(() => {
                  this.submit();
                })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding({ top: 12, bottom: 12 })
          }
          GridCol({ span: { xs: 12, sm: 12, md: 6, lg: 6 } }) {
            Column() {
              Text('演示账号，点一张卡片即可填入')
                .fontSize(13)
                .fontColor($r('app.color.text_secondary'))
                .margin({ bottom: 8 })
                .width('100%')
              ForEach(this.accounts, (item: DemoAccount) => {
                this.accountCard(item);
              }, (item: DemoAccount) => item.staffNo)
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
          }
        }
        .width('100%')
        .constraintSize({ maxWidth: 1080 })
      }
      .width('100%')
      .padding({ left: 24, right: 24, top: 32, bottom: 32 })
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .align(Alignment.Top)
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
    .padding(14)
    .margin({ bottom: 10 })
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .border({ width: 1, color: $r('app.color.line') })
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
