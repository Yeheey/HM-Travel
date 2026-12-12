import { Segment, Trip, User } from '../model/Types';
import { CityInfo } from '../model/Types';
import { searchCities, seatOptions, transportModes } from '../data/Catalog';
import { cloneSegments } from '../domain/Clone';
import { TravelEngine } from '../domain/Engine';
import { AppStore } from '../domain/Store';
import { PageHeader } from './Widgets';

@Component
export struct TripFormView {
  @ObjectLink store: AppStore;
  @State docId: string = '';
  @State version: number = 1;
  @State supplement: boolean = false;
  @State reason: string = '';
  @State supplementReason: string = '';
  @State startDate: string = '';
  @State endDate: string = '';
  @State transportText: string = '0';
  @State hotelText: string = '0';
  @State localText: string = '0';
  @State otherText: string = '0';
  @State totalText: string = '0';
  @State manualTotal: boolean = false;
  @State overReason: string = '';
  @State segments: Segment[] = [];
  @State companionIds: string[] = [];
  @State cityTarget: string = '';
  @State cityKeyword: string = '';
  @State preview: string = '';

  aboutToAppear(): void {
    this.docId = this.store.top().docId;
    const trip = this.store.findTrip(this.docId);
    if (trip === null) {
      return;
    }
    this.version = trip.version;
    this.supplement = trip.supplement;
    this.reason = trip.reason;
    this.supplementReason = trip.supplementReason;
    this.startDate = trip.startDate;
    this.endDate = trip.endDate;
    this.transportText = `${trip.transport}`;
    this.hotelText = `${trip.hotel}`;
    this.localText = `${trip.localFee}`;
    this.otherText = `${trip.otherFee}`;
    this.totalText = `${trip.total}`;
    this.manualTotal = trip.manualTotal;
    this.overReason = trip.overReason;
    this.segments = cloneSegments(trip.segments);
    this.companionIds = trip.companionIds;
  }

  build() {
    Stack() {
      Column() {
        PageHeader({
          title: this.supplement ? '补申请' : '出差申请',
          onBack: (): void => {
            this.store.back();
          }
        })
        Scroll() {
          Column() {
            this.block('事由', this.reason, '请写清客户或事项，4 到 200 字', (value: string) => {
              this.reason = value;
            })
            if (this.supplement) {
              this.block('补单原因', this.supplementReason, '至少 10 个字', (value: string) => {
                this.supplementReason = value;
              })
            }
            this.line('开始日期', this.startDate, (value: string) => {
              this.startDate = value;
            })
            this.line('结束日期', this.endDate, (value: string) => {
              this.endDate = value;
            })
            Text('行程')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_primary'))
              .width('100%')
              .margin({ top: 16, bottom: 8 })
            ForEach(this.segments, (seg: Segment, index: number) => {
              this.segmentCard(seg, index);
            }, (_seg: Segment, index: number) => `seg${index}`)
            Text('添加一段')
              .fontSize(14)
              .fontColor($r('app.color.primary'))
              .margin({ top: 8 })
              .onClick(() => {
                this.addSegment();
              })
            this.line('交通预计', this.transportText, (value: string) => {
              this.transportText = value;
              this.refreshTotal();
            })
            this.line('住宿预计', this.hotelText, (value: string) => {
              this.hotelText = value;
              this.refreshTotal();
            })
            this.line('市内交通', this.localText, (value: string) => {
              this.localText = value;
              this.refreshTotal();
            })
            this.line('其他', this.otherText, (value: string) => {
              this.otherText = value;
              this.refreshTotal();
            })
            Row() {
              Checkbox()
                .select(this.manualTotal)
                .onChange((value: boolean) => {
                  this.manualTotal = value;
                  this.refreshTotal();
                })
              Text('手工填写预计总额')
                .fontSize(14)
                .margin({ left: 8 })
                .fontColor($r('app.color.text_primary'))
            }
            .margin({ top: 12 })
            this.line('预计总额', this.totalText, (value: string) => {
              this.totalText = value;
              this.manualTotal = true;
            })
            this.block('超标原因', this.overReason, '超标时至少 10 个字', (value: string) => {
              this.overReason = value;
            })
            Text('同行人')
              .fontSize(14)
              .fontColor($r('app.color.text_secondary'))
              .margin({ top: 12 })
              .width('100%')
            ForEach(this.mates(), (user: User) => {
              Text(`${this.hasMate(user.id) ? '已选' : '选择'} ${user.name} · ${user.department}`)
                .fontSize(14)
                .fontColor($r('app.color.text_primary'))
                .padding({ top: 8, bottom: 8 })
                .width('100%')
                .onClick(() => {
                  this.toggleMate(user.id);
                })
            }, (user: User) => user.id)
            if (this.preview.length > 0) {
              Text(this.preview)
                .fontSize(13)
                .fontColor($r('app.color.text_primary'))
                .margin({ top: 12 })
                .width('100%')
            }
            Row() {
              Button('保存草稿')
                .layoutWeight(1)
                .height(44)
                .borderRadius(22)
                .backgroundColor($r('app.color.primary_soft'))
                .fontColor($r('app.color.primary'))
                .onClick(() => {
                  this.save(false);
                })
              Button('提交')
                .layoutWeight(1)
                .height(44)
                .borderRadius(22)
                .margin({ left: 8 })
                .backgroundColor($r('app.color.primary'))
                .onClick(() => {
                  this.save(true);
                })
            }
            .width('100%')
            .margin({ top: 16, bottom: 28 })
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
      if (this.cityTarget.length > 0) {
        this.cityPicker()
      }
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  block(label: string, text: string, hint: string, onEdit: (value: string) => void) {
    Text(label)
      .fontSize(14)
      .fontColor($r('app.color.text_secondary'))
      .margin({ top: 12 })
    TextArea({ text: text, placeholder: hint })
      .width('100%')
      .height(72)
      .margin({ top: 6 })
      .backgroundColor($r('app.color.card_bg'))
      .onChange(onEdit)
  }

  @Builder
  line(label: string, text: string, onEdit: (value: string) => void) {
    Row() {
      Text(label)
        .width(88)
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
      TextInput({ text: text, placeholder: label === '开始日期' || label === '结束日期' ? 'YYYY-MM-DD' : '0' })
        .layoutWeight(1)
        .height(40)
        .backgroundColor($r('app.color.card_bg'))
        .onChange(onEdit)
    }
    .width('100%')
    .margin({ top: 10 })
  }

  @Builder
  segmentCard(seg: Segment, index: number) {
    Column() {
      Row() {
        Text(`第 ${index + 1} 段`)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .layoutWeight(1)
        if (this.segments.length > 1) {
          Text('删除')
            .fontSize(13)
            .fontColor($r('app.color.danger'))
            .onClick(() => {
              this.removeSegment(index);
            })
        }
      }
      .width('100%')
      this.cityButton('出发', seg.fromCity, `${index}-from`)
      this.cityButton('到达', seg.toCity, `${index}-to`)
      TextInput({ text: seg.date, placeholder: '出发日期 YYYY-MM-DD' })
        .width('100%')
        .height(40)
        .margin({ top: 8 })
        .onChange((value: string) => {
          this.updateSegment(index, 'date', value);
        })
      Scroll() {
        Row() {
          ForEach(transportModes(), (mode: string) => {
            Text(mode)
              .fontSize(12)
              .fontColor(seg.mode === mode ? $r('app.color.on_primary') : $r('app.color.text_secondary'))
              .backgroundColor(seg.mode === mode ? $r('app.color.primary') : $r('app.color.page_bg'))
              .borderRadius(12)
              .padding({ left: 8, right: 8, top: 4, bottom: 4 })
              .margin({ right: 6 })
              .onClick(() => {
                this.updateSegment(index, 'mode', mode);
              })
          }, (mode: string) => `${index}${mode}`)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .height(36)
      .margin({ top: 8 })
      if (seatOptions(seg.mode).length > 0) {
        Scroll() {
          Row() {
            ForEach(seatOptions(seg.mode), (seat: string) => {
              Text(seat)
                .fontSize(12)
                .fontColor(seg.seat === seat ? $r('app.color.on_primary') : $r('app.color.text_secondary'))
                .backgroundColor(seg.seat === seat ? $r('app.color.primary') : $r('app.color.page_bg'))
                .borderRadius(12)
                .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                .margin({ right: 6 })
                .onClick(() => {
                  this.updateSegment(index, 'seat', seat);
                })
            }, (seat: string) => `${index}${seat}`)
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .height(36)
        .margin({ top: 8 })
      }
      TextInput({ text: `${seg.stayNights}`, placeholder: '住宿夜数' })
        .width('100%')
        .height(40)
        .margin({ top: 8 })
        .type(InputType.Number)
        .onChange((value: string) => {
          this.updateSegment(index, 'nights', value);
        })
    }
    .width('100%')
    .padding(12)
    .margin({ bottom: 8 })
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(12)
  }

  @Builder
  cityButton(label: string, value: string, target: string) {
    Row() {
      Text(label)
        .width(48)
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
      Text(value.length === 0 ? '选择城市' : value)
        .fontSize(14)
        .fontColor($r('app.color.text_primary'))
    }
    .width('100%')
    .height(36)
    .margin({ top: 6 })
    .onClick(() => {
      this.cityTarget = target;
      this.cityKeyword = '';
    })
  }

  @Builder
  cityPicker() {
    Column() {
      Column() {
        Text('选择城市')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
        TextInput({ text: this.cityKeyword, placeholder: '搜索城市' })
          .width('100%')
          .height(40)
          .margin({ top: 8 })
          .onChange((value: string) => {
            this.cityKeyword = value;
          })
        List() {
          ForEach(searchCities(this.cityKeyword), (city: CityInfo) => {
            ListItem() {
              Text(`${city.name} · ${city.tier}`)
                .width('100%')
                .padding(12)
                .fontSize(15)
                .onClick(() => {
                  this.pickCity(city.name);
                })
            }
          }, (city: CityInfo) => city.name)
        }
        .layoutWeight(1)
        .width('100%')
        Text('关闭')
          .fontColor($r('app.color.primary'))
          .padding(12)
          .onClick(() => {
            this.cityTarget = '';
          })
      }
      .width('86%')
      .height('70%')
      .padding(16)
      .backgroundColor($r('app.color.card_bg'))
      .borderRadius(16)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor('#66000000')
  }

  private save(submit: boolean): void {
    const draft = this.collect();
    const saved = TravelEngine.saveTrip(this.store, this.store.userId, draft);
    if (!saved.ok) {
      this.preview = saved.message;
      this.store.tell(saved.message);
      return;
    }
    const fresh = this.store.findTrip(this.docId);
    if (fresh !== null) {
      this.version = fresh.version;
    }
    if (!submit) {
      const look = TravelEngine.previewTrip(this.store, this.docId);
      this.preview = look.ok ? `已保存。${look.message}。审批链：${TravelEngine.chainText(look.nodes)}` : `已保存。${look.message}`;
      this.store.tell('草稿已保存');
      return;
    }
    const preview = TravelEngine.previewTrip(this.store, this.docId);
    if (!preview.ok) {
      const extra = preview.overItems.length > 0 ? `\n${preview.overItems.join('\n')}` : '';
      this.preview = `${preview.message}${extra}`;
      this.store.tell(preview.message);
      return;
    }
    const result = TravelEngine.submitTrip(this.store, this.store.userId, this.docId, this.version);
    this.store.tell(result.message);
    if (result.ok) {
      this.store.back();
      this.store.openTrip(this.docId);
    }
  }

  private collect(): Trip {
    const trip = new Trip();
    trip.id = this.docId;
    trip.version = this.version;
    trip.reason = this.reason;
    trip.supplementReason = this.supplementReason;
    trip.startDate = this.startDate.trim();
    trip.endDate = this.endDate.trim();
    trip.transport = this.num(this.transportText);
    trip.hotel = this.num(this.hotelText);
    trip.localFee = this.num(this.localText);
    trip.otherFee = this.num(this.otherText);
    trip.total = this.num(this.totalText);
    trip.manualTotal = this.manualTotal;
    trip.overReason = this.overReason;
    trip.segments = cloneSegments(this.segments);
    trip.companionIds = this.companionIds;
    return trip;
  }

  private num(text: string): number {
    const value = Number(text);
    if (Number.isNaN(value)) {
      return 0;
    }
    return value;
  }

  private refreshTotal(): void {
    if (this.manualTotal) {
      return;
    }
    const total = this.num(this.transportText) + this.num(this.hotelText) + this.num(this.localText) +
      this.num(this.otherText);
    this.totalText = `${Math.round(total * 100) / 100}`;
  }

  private addSegment(): void {
    const seg = new Segment();
    if (this.segments.length > 0) {
      seg.fromCity = this.segments[this.segments.length - 1].toCity;
    }
    const next = cloneSegments(this.segments);
    next.push(seg);
    this.segments = next;
  }

  private removeSegment(index: number): void {
    const next: Segment[] = [];
    for (let i = 0; i < this.segments.length; i++) {
      if (i !== index) {
        next.push(this.segments[i]);
      }
    }
    this.segments = next;
  }

  private updateSegment(index: number, field: string, value: string): void {
    const next = cloneSegments(this.segments);
    if (index < 0 || index >= next.length) {
      return;
    }
    if (field === 'date') {
      next[index].date = value.trim();
    } else if (field === 'mode') {
      next[index].mode = value;
      next[index].seat = '';
    } else if (field === 'seat') {
      next[index].seat = value;
    } else if (field === 'nights') {
      const nights = Number(value);
      next[index].stayNights = Number.isNaN(nights) ? 0 : nights;
    }
    this.segments = next;
  }

  private pickCity(name: string): void {
    const parts = this.cityTarget.split('-');
    const index = Number(parts[0]);
    const which = parts.length > 1 ? parts[1] : '';
    const next = cloneSegments(this.segments);
    if (index >= 0 && index < next.length) {
      if (which === 'from') {
        next[index].fromCity = name;
      } else {
        next[index].toCity = name;
      }
      this.segments = next;
    }
    this.cityTarget = '';
  }

  private mates(): User[] {
    const list: User[] = [];
    for (let i = 0; i < this.store.users.length; i++) {
      const user = this.store.users[i];
      if (user.active && user.id !== this.store.userId) {
        list.push(user);
      }
    }
    return list;
  }

  private hasMate(id: string): boolean {
    for (let i = 0; i < this.companionIds.length; i++) {
      if (this.companionIds[i] === id) {
        return true;
      }
    }
    return false;
  }

  private toggleMate(id: string): void {
    const next: string[] = [];
    let found = false;
    for (let i = 0; i < this.companionIds.length; i++) {
      if (this.companionIds[i] === id) {
        found = true;
      } else {
        next.push(this.companionIds[i]);
      }
    }
    if (!found) {
      next.push(id);
    }
    this.companionIds = next;
  }
}
