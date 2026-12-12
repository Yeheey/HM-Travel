import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { Expense, ExpenseLine, MealDay, Trip } from '../model/Types';
import { invoiceTitles, seatOptions } from '../data/Catalog';
import { cloneLines, cloneMeals } from '../domain/Clone';
import { TravelEngine } from '../domain/Engine';
import { money } from '../domain/Format';
import { AppStore } from '../domain/Store';
import { BankAccount } from '../model/Types';
import { PageHeader } from './Widgets';

@Component
export struct ExpenseFormView {
  @ObjectLink store: AppStore;
  @State docId: string = '';
  @State version: number = 1;
  @State tripId: string = '';
  @State note: string = '';
  @State bankId: string = '';
  @State lines: ExpenseLine[] = [];
  @State meals: MealDay[] = [];
  @State hint: string = '';

  aboutToAppear(): void {
    this.docId = this.store.top().docId;
    const expense = this.store.findExpense(this.docId);
    if (expense === null) {
      return;
    }
    this.version = expense.version;
    this.tripId = expense.tripId;
    this.note = expense.note;
    this.bankId = expense.bankId;
    this.lines = cloneLines(expense.lines);
    this.meals = cloneMeals(expense.meals);
  }

  build() {
    Column() {
      PageHeader({
        title: '报销单',
        onBack: (): void => {
          this.store.back();
        }
      })
      Scroll() {
        Column() {
          Text(this.tripText())
            .fontSize(14)
            .fontColor($r('app.color.text_primary'))
            .width('100%')
          Text('餐补可取消某天，不能提高')
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
            .margin({ top: 8 })
            .width('100%')
          ForEach(this.meals, (meal: MealDay, index: number) => {
            Text(`${meal.kept ? '发放' : '已取消'}  ${meal.date}  ${meal.city}  ¥${money(meal.amount)}`)
              .fontSize(13)
              .width('100%')
              .padding({ top: 6, bottom: 6 })
              .onClick(() => {
                this.toggleMeal(index);
              })
          }, (meal: MealDay) => meal.date)
          Text('费用明细')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .margin({ top: 12 })
            .width('100%')
          ForEach(this.lines, (line: ExpenseLine, index: number) => {
            this.lineCard(line, index);
          }, (line: ExpenseLine) => line.id)
          Text('添加费用')
            .fontSize(14)
            .fontColor($r('app.color.primary'))
            .margin({ top: 8 })
            .onClick(() => {
              this.addLine();
            })
          Text('收款账户')
            .fontSize(14)
            .margin({ top: 16 })
            .width('100%')
          ForEach(this.myBanks(), (bank: BankAccount) => {
            Text(`${bank.isDefault ? '默认 ' : ''}${bank.bank} 尾号${bank.tail}${bank.enabled ? '' : ' 已停用'}`)
              .fontSize(14)
              .width('100%')
              .padding({ top: 8, bottom: 8 })
              .backgroundColor(this.bankId === bank.id ? $r('app.color.primary_soft') : $r('app.color.card_bg'))
              .borderRadius(8)
              .onClick(() => {
                if (bank.enabled) {
                  this.bankId = bank.id;
                }
              })
          }, (bank: BankAccount) => bank.id)
          Text('去添加账户')
            .fontSize(13)
            .fontColor($r('app.color.primary'))
            .margin({ top: 6 })
            .onClick(() => {
              this.store.push('account', '');
            })
          TextArea({ text: this.note, placeholder: '报销说明。超过申请 20% 时必填' })
            .width('100%')
            .height(72)
            .margin({ top: 12 })
            .onChange((value: string) => {
              this.note = value;
            })
          Text(`当前合计 ¥${money(this.total())}`)
            .fontSize(15)
            .margin({ top: 8 })
            .width('100%')
          if (this.hint.length > 0) {
            Text(this.hint).fontSize(13).fontColor($r('app.color.warn')).margin({ top: 8 }).width('100%')
          }
          Button('提交报销')
            .width('100%')
            .height(44)
            .borderRadius(22)
            .margin({ top: 16, bottom: 28 })
            .backgroundColor($r('app.color.primary'))
            .onClick(() => {
              this.submit();
            })
        }
        .padding({ left: 16, right: 16 })
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  lineCard(line: ExpenseLine, index: number) {
    Column() {
      Row() {
        Text(`${line.kind.length === 0 ? '费用' : line.kind}  ¥${money(line.amount)}`)
          .layoutWeight(1)
        Text('删除').fontColor($r('app.color.danger')).onClick(() => {
          this.removeLine(index);
        })
      }
      .width('100%')
      Scroll() {
        Row() {
          ForEach(['交通', '住宿', '市内交通', '其他'], (kind: string) => {
            Text(kind)
              .fontSize(12)
              .margin({ right: 6 })
              .padding({ left: 8, right: 8, top: 4, bottom: 4 })
              .borderRadius(10)
              .fontColor(line.kind === kind ? $r('app.color.on_primary') : $r('app.color.text_secondary'))
              .backgroundColor(line.kind === kind ? $r('app.color.primary') : $r('app.color.page_bg'))
              .onClick(() => {
                this.patch(index, 'kind', kind);
              })
          }, (kind: string) => `${line.id}${kind}`)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .height(34)
      .margin({ top: 6 })
      TextInput({ text: line.date, placeholder: '发生日期 YYYY-MM-DD' }).height(44).borderRadius(12).backgroundColor($r('app.color.card_bg')).padding({ left: 12, right: 12 }).onChange((value: string) => {
        this.patch(index, 'date', value);
      })
      TextInput({ text: line.city, placeholder: '城市，如上海' }).height(44).borderRadius(12).backgroundColor($r('app.color.card_bg')).padding({ left: 12, right: 12 }).margin({ top: 6 }).onChange((value: string) => {
        this.patch(index, 'city', value);
      })
      TextInput({ text: `${line.amount}`, placeholder: '金额' }).type(InputType.Number).height(44).borderRadius(12).backgroundColor($r('app.color.card_bg')).padding({ left: 12, right: 12 }).margin({ top: 6 })
        .onChange((value: string) => {
          this.patch(index, 'amount', value);
        })
      if (line.kind === '住宿') {
        TextInput({ text: `${line.nights}`, placeholder: '住宿夜数' }).type(InputType.Number).height(44).borderRadius(12).backgroundColor($r('app.color.card_bg')).padding({ left: 12, right: 12 }).margin({ top: 6 })
          .onChange((value: string) => {
            this.patch(index, 'nights', value);
          })
      }
      if (line.kind === '交通') {
        Scroll() {
          Row() {
            ForEach(this.allSeats(), (seat: string) => {
              Text(seat)
                .fontSize(12)
                .margin({ right: 6 })
                .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                .borderRadius(10)
                .fontColor(line.seat === seat ? $r('app.color.on_primary') : $r('app.color.text_secondary'))
                .backgroundColor(line.seat === seat ? $r('app.color.primary') : $r('app.color.page_bg'))
                .onClick(() => {
                  this.patch(index, 'seat', seat);
                })
            }, (seat: string) => `${line.id}${seat}`)
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .height(34)
        .margin({ top: 6 })
      }
      TextInput({ text: line.invoiceNo, placeholder: '发票号码 8-20 位' }).height(44).borderRadius(12).backgroundColor($r('app.color.card_bg')).padding({ left: 12, right: 12 }).margin({ top: 6 })
        .onChange((value: string) => {
          this.patch(index, 'invoiceNo', value);
        })
      TextInput({ text: line.invoiceDate, placeholder: '开票日期 YYYY-MM-DD' }).height(44).borderRadius(12).backgroundColor($r('app.color.card_bg')).padding({ left: 12, right: 12 }).margin({ top: 6 })
        .onChange((value: string) => {
          this.patch(index, 'invoiceDate', value);
        })
      TextInput({ text: line.buyer, placeholder: '发票抬头' }).height(44).borderRadius(12).backgroundColor($r('app.color.card_bg')).padding({ left: 12, right: 12 }).margin({ top: 6 }).onChange((value: string) => {
        this.patch(index, 'buyer', value);
      })
      TextInput({ text: line.overReason, placeholder: '超标原因，超标时至少 10 字' }).height(44).borderRadius(12).backgroundColor($r('app.color.card_bg')).padding({ left: 12, right: 12 }).margin({ top: 6 })
        .onChange((value: string) => {
          this.patch(index, 'overReason', value);
        })
      Row() {
        Text(line.fileName.length === 0 ? '未添加影像' : line.fileName)
          .fontSize(12)
          .layoutWeight(1)
          .fontColor($r('app.color.text_secondary'))
        Text('相册').fontSize(13).fontColor($r('app.color.primary')).onClick(() => {
          this.pickPhoto(index);
        })
        Text('演示影像').fontSize(13).fontColor($r('app.color.primary')).margin({ left: 12 }).onClick(() => {
          this.patch(index, 'file', '演示影像.jpg');
        })
      }
      .width('100%')
      .margin({ top: 8 })
    }
    .width('100%')
    .padding(10)
    .margin({ top: 8 })
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(12)
  }

  private submit(): void {
    const draft = new Expense();
    draft.id = this.docId;
    draft.tripId = this.tripId;
    draft.note = this.note;
    draft.bankId = this.bankId;
    draft.lines = cloneLines(this.lines);
    draft.meals = cloneMeals(this.meals);
    const fresh = this.store.findExpense(this.docId);
    const version = fresh === null ? this.version : fresh.version;
    const result = TravelEngine.submitExpense(this.store, this.store.userId, draft, version);
    this.hint = result.message;
    this.store.tell(result.message);
    if (result.ok) {
      this.store.back();
      this.store.openExpense(this.docId);
    }
  }

  private tripText(): string {
    const trip: Trip | null = this.store.findTrip(this.tripId);
    if (trip === null) {
      return '未关联出差申请';
    }
    return `${trip.no}  ${trip.reason}`;
  }

  private total(): number {
    let sum = 0;
    for (let i = 0; i < this.lines.length; i++) {
      sum += this.lines[i].amount;
    }
    for (let i = 0; i < this.meals.length; i++) {
      if (this.meals[i].kept) {
        sum += this.meals[i].amount;
      }
    }
    return Math.round(sum * 100) / 100;
  }

  private toggleMeal(index: number): void {
    const next = cloneMeals(this.meals);
    if (index < 0 || index >= next.length) {
      return;
    }
    next[index].kept = !next[index].kept;
    this.meals = next;
  }

  private addLine(): void {
    const line = new ExpenseLine();
    line.id = `local_${Date.now()}_${this.lines.length}`;
    line.kind = '交通';
    line.buyer = invoiceTitles()[0];
    const trip = this.store.findTrip(this.tripId);
    if (trip !== null) {
      line.date = trip.startDate;
      if (trip.segments.length > 0) {
        line.city = trip.segments[0].toCity;
      }
    }
    const next = cloneLines(this.lines);
    next.push(line);
    this.lines = next;
  }

  private removeLine(index: number): void {
    const next: ExpenseLine[] = [];
    for (let i = 0; i < this.lines.length; i++) {
      if (i !== index) {
        next.push(this.lines[i]);
      }
    }
    this.lines = next;
  }

  private patch(index: number, field: string, value: string): void {
    const next = cloneLines(this.lines);
    if (index < 0 || index >= next.length) {
      return;
    }
    const line = next[index];
    if (field === 'kind') {
      line.kind = value;
    } else if (field === 'date') {
      line.date = value.trim();
    } else if (field === 'city') {
      line.city = value.trim();
    } else if (field === 'amount') {
      const amount = Number(value);
      line.amount = Number.isNaN(amount) ? 0 : amount;
    } else if (field === 'nights') {
      const nights = Number(value);
      line.nights = Number.isNaN(nights) ? 0 : nights;
    } else if (field === 'seat') {
      line.seat = value;
    } else if (field === 'invoiceNo') {
      line.invoiceNo = value.trim();
    } else if (field === 'invoiceDate') {
      line.invoiceDate = value.trim();
    } else if (field === 'buyer') {
      line.buyer = value;
    } else if (field === 'overReason') {
      line.overReason = value;
    } else if (field === 'file') {
      line.fileName = value;
    }
    this.lines = next;
  }

  private allSeats(): string[] {
    const list: string[] = [];
    const groups: string[][] = [seatOptions('飞机'), seatOptions('高铁/动车'), seatOptions('火车')];
    for (let i = 0; i < groups.length; i++) {
      for (let n = 0; n < groups[i].length; n++) {
        list.push(groups[i][n]);
      }
    }
    return list;
  }

  private myBanks(): BankAccount[] {
    const list: BankAccount[] = [];
    for (let i = 0; i < this.store.banks.length; i++) {
      if (this.store.banks[i].userId === this.store.userId) {
        list.push(this.store.banks[i]);
      }
    }
    return list;
  }

  private pickPhoto(index: number): void {
    const picker = new photoAccessHelper.PhotoViewPicker();
    const option = new photoAccessHelper.PhotoSelectOptions();
    option.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
    option.maxSelectNumber = 1;
    picker.select(option).then((result: photoAccessHelper.PhotoSelectResult) => {
      if (result.photoUris.length === 0) {
        return;
      }
      this.patch(index, 'file', '相册图片');
    }).catch(() => {
      this.hint = '相册未打开，可改用演示影像';
    });
  }
}
