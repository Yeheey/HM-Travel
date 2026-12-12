import { bankNames } from '../data/Catalog';
import { TravelEngine } from '../domain/Engine';
import { AppStore } from '../domain/Store';
import { BankAccount } from '../model/Types';
import { PageHeader } from './Widgets';

@Component
export struct AccountView {
  @ObjectLink store: AppStore;
  @State bankName: string = '工商银行';
  @State branch: string = '';
  @State cardNo: string = '';
  @State hint: string = '';

  build() {
    Column() {
      PageHeader({
        title: '收款账户',
        onBack: (): void => {
          this.store.back();
        }
      })
      Scroll() {
        Column() {
          Text('户名与档案姓名一致，保存后只显示卡号后四位。')
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
            .width('100%')
          ForEach(this.mine(), (item: BankAccount) => {
            Row() {
              Column() {
                Text(`${item.bank} 尾号${item.tail}${item.isDefault ? '  默认' : ''}`)
                  .fontSize(15)
                  .fontColor($r('app.color.text_primary'))
                Text(`${item.accountName}  ${item.branch}${item.enabled ? '' : '  已停用'}`)
                  .fontSize(12)
                  .fontColor($r('app.color.text_secondary'))
                  .margin({ top: 4 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              if (item.enabled && !item.isDefault) {
                Text('设为默认').fontSize(12).fontColor($r('app.color.primary')).onClick(() => {
                  this.apply(TravelEngine.setDefaultBank(this.store, this.store.userId, item.id).message);
                })
              }
              if (item.enabled) {
                Text('停用').fontSize(12).fontColor($r('app.color.danger')).margin({ left: 12 }).onClick(() => {
                  this.apply(TravelEngine.disableBank(this.store, this.store.userId, item.id).message);
                })
              }
            }
            .width('100%')
            .padding(12)
            .margin({ top: 8 })
            .backgroundColor($r('app.color.card_bg'))
            .borderRadius(16)
            .border({ width: 1, color: $r('app.color.line') })
          }, (item: BankAccount) => item.id)
          Text('新增账户').fontSize(16).fontWeight(FontWeight.Medium).margin({ top: 16 }).width('100%')
          Scroll() {
            Row() {
              ForEach(bankNames(), (name: string) => {
                Text(name)
                  .fontSize(12)
                  .margin({ right: 8 })
                  .padding({ left: 8, right: 8, top: 6, bottom: 6 })
                  .borderRadius(12)
                  .fontColor(this.bankName === name ? $r('app.color.on_primary') : $r('app.color.text_secondary'))
                  .backgroundColor(this.bankName === name ? $r('app.color.primary') : $r('app.color.card_bg'))
                  .onClick(() => {
                    this.bankName = name;
                  })
              }, (name: string) => name)
            }
          }
          .scrollable(ScrollDirection.Horizontal)
          .height(40)
          .margin({ top: 8 })
          TextInput({ text: this.branch, placeholder: '开户支行，选填' }).margin({ top: 8 }).onChange((value: string) => {
            this.branch = value;
          })
          TextInput({ text: this.cardNo, placeholder: '银行卡号 12-19 位' }).type(InputType.Number).margin({ top: 8 })
            .onChange((value: string) => {
              this.cardNo = value;
            })
          Button('保存').width('100%').height(44).borderRadius(22).margin({ top: 12 }).backgroundColor($r('app.color.primary'))
            .onClick(() => {
              const result = TravelEngine.addBank(this.store, this.store.userId, this.bankName, this.branch, this.cardNo);
              this.apply(result.message);
              if (result.ok) {
                this.cardNo = '';
                this.branch = '';
              }
            })
          if (this.hint.length > 0) {
            Text(this.hint).fontSize(13).margin({ top: 8 }).fontColor($r('app.color.text_primary'))
          }
        }
        .padding(16)
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
  }

  private mine(): BankAccount[] {
    const list: BankAccount[] = [];
    for (let i = 0; i < this.store.banks.length; i++) {
      if (this.store.banks[i].userId === this.store.userId) {
        list.push(this.store.banks[i]);
      }
    }
    return list;
  }

  private apply(message: string): void {
    this.hint = message;
    this.store.tell(message);
  }
}
