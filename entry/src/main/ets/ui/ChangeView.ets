import { Segment, Trip } from '../model/Types';
import { CityInfo } from '../model/Types';
import { searchCities, seatOptions, transportModes } from '../data/Catalog';
import { cloneSegments } from '../domain/Clone';
import { TravelEngine } from '../domain/Engine';
import { AppStore } from '../domain/Store';
import { PageHeader } from './Widgets';

@Component
export struct ChangeView {
  @ObjectLink store: AppStore;
  @State tripId: string = '';
  @State reasonText: string = '';
  @State keepReason: string = '';
  @State startDate: string = '';
  @State endDate: string = '';
  @State transportText: string = '0';
  @State hotelText: string = '0';
  @State localText: string = '0';
  @State otherText: string = '0';
  @State overReason: string = '';
  @State segments: Segment[] = [];
  @State cityTarget: string = '';
  @State cityKeyword: string = '';
  @State hint: string = '';

  aboutToAppear(): void {
    this.tripId = this.store.top().docId;
    const trip = this.store.findTrip(this.tripId);
    if (trip === null) {
      return;
    }
    this.keepReason = trip.reason;
    this.startDate = trip.startDate;
    this.endDate = trip.endDate;
    this.transportText = `${trip.transport}`;
    this.hotelText = `${trip.hotel}`;
    this.localText = `${trip.localFee}`;
    this.otherText = `${trip.otherFee}`;
    this.overReason = trip.overReason;
    this.segments = cloneSegments(trip.segments);
  }

  build() {
    Stack() {
      Column() {
        PageHeader({
          title: '变更行程',
          onBack: (): void => {
            this.store.back();
          }
        })
        Scroll() {
          Column() {
            Text('变更通过前，详情仍显示原行程。')
              .fontSize(12)
              .fontColor($r('app.color.text_secondary'))
              .width('100%')
            TextArea({ text: this.reasonText, placeholder: '变更原因，至少 5 个字' })
              .width('100%')
              .height(72)
              .margin({ top: 8 })
              .onChange((value: string) => {
                this.reasonText = value;
              })
            this.field('开始日期', this.startDate, (value: string) => {
              this.startDate = value;
            })
            this.field('结束日期', this.endDate, (value: string) => {
              this.endDate = value;
            })
            ForEach(this.segments, (seg: Segment, index: number) => {
              this.card(seg, index);
            }, (_seg: Segment, index: number) => `c${index}`)
            this.field('交通', this.transportText, (value: string) => {
              this.transportText = value;
            })
            this.field('住宿', this.hotelText, (value: string) => {
              this.hotelText = value;
            })
            this.field('市内', this.localText, (value: string) => {
              this.localText = value;
            })
            this.field('其他', this.otherText, (value: string) => {
              this.otherText = value;
            })
            TextArea({ text: this.overReason, placeholder: '若新行程超标，请填写原因' })
              .width('100%')
              .height(64)
              .margin({ top: 8 })
              .onChange((value: string) => {
                this.overReason = value;
              })
            if (this.hint.length > 0) {
              Text(this.hint).fontSize(13).fontColor($r('app.color.warn')).margin({ top: 8 }).width('100%')
            }
            Button('提交变更')
              .width('100%')
              .height(44)
              .borderRadius(22)
              .margin({ top: 16, bottom: 24 })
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
      }
      .width('100%')
      .height('100%')
      if (this.cityTarget.length > 0) {
        Column() {
          Column() {
            TextInput({ placeholder: '搜索城市' })
              .width('100%')
              .onChange((value: string) => {
                this.cityKeyword = value;
              })
            List() {
              ForEach(searchCities(this.cityKeyword), (city: CityInfo) => {
                ListItem() {
                  Text(`${city.name} · ${city.tier}`).padding(12).onClick(() => {
                    this.applyCity(city.name);
                  })
                }
              }, (city: CityInfo) => city.name)
            }
            .height(240)
            Text('关闭').fontColor($r('app.color.primary')).padding(8).onClick(() => {
              this.cityTarget = '';
            })
          }
          .width('86%')
          .padding(12)
          .backgroundColor($r('app.color.card_bg'))
          .borderRadius(12)
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor('#66000000')
      }
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  field(label: string, text: string, onEdit: (value: string) => void) {
    Row() {
      Text(label).width(72).fontSize(14).fontColor($r('app.color.text_secondary'))
      TextInput({ text: text }).layoutWeight(1).height(40).onChange(onEdit)
    }
    .width('100%')
    .margin({ top: 8 })
  }

  @Builder
  card(seg: Segment, index: number) {
    Column() {
      Text(`${seg.fromCity} → ${seg.toCity}`).fontSize(14).width('100%')
      Text('改到达城市').fontSize(12).fontColor($r('app.color.primary')).onClick(() => {
        this.cityTarget = `${index}`;
      })
      TextInput({ text: seg.date, placeholder: '出发日期' }).margin({ top: 6 }).onChange((value: string) => {
        this.patch(index, 'date', value);
      })
      TextInput({ text: `${seg.stayNights}`, placeholder: '住宿夜数' }).type(InputType.Number).margin({ top: 6 })
        .onChange((value: string) => {
          this.patch(index, 'nights', value);
        })
      Scroll() {
        Row() {
          ForEach(transportModes(), (mode: string) => {
            Text(mode)
              .fontSize(12)
              .margin({ right: 6 })
              .padding({ left: 6, right: 6, top: 4, bottom: 4 })
              .borderRadius(10)
              .fontColor(seg.mode === mode ? $r('app.color.on_primary') : $r('app.color.text_secondary'))
              .backgroundColor(seg.mode === mode ? $r('app.color.primary') : $r('app.color.page_bg'))
              .onClick(() => {
                this.patch(index, 'mode', mode);
              })
          }, (mode: string) => `${index}${mode}`)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .height(34)
      .margin({ top: 6 })
      if (seatOptions(seg.mode).length > 0) {
        Scroll() {
          Row() {
            ForEach(seatOptions(seg.mode), (seat: string) => {
              Text(seat)
                .fontSize(12)
                .margin({ right: 6 })
                .padding({ left: 6, right: 6, top: 4, bottom: 4 })
                .borderRadius(10)
                .fontColor(seg.seat === seat ? $r('app.color.on_primary') : $r('app.color.text_secondary'))
                .backgroundColor(seg.seat === seat ? $r('app.color.primary') : $r('app.color.page_bg'))
                .onClick(() => {
                  this.patch(index, 'seat', seat);
                })
            }, (seat: string) => `${index}${seat}`)
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .height(34)
        .margin({ top: 6 })
      }
    }
    .width('100%')
    .padding(10)
    .margin({ top: 8 })
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(12)
  }

  private submit(): void {
    const draft = new Trip();
    draft.reason = this.keepReason;
    draft.startDate = this.startDate.trim();
    draft.endDate = this.endDate.trim();
    draft.transport = this.num(this.transportText);
    draft.hotel = this.num(this.hotelText);
    draft.localFee = this.num(this.localText);
    draft.otherFee = this.num(this.otherText);
    draft.total = draft.transport + draft.hotel + draft.localFee + draft.otherFee;
    draft.manualTotal = false;
    draft.overReason = this.overReason;
    draft.segments = cloneSegments(this.segments);
    const result = TravelEngine.submitChange(this.store, this.store.userId, this.tripId, draft, this.reasonText);
    this.hint = result.message;
    this.store.tell(result.message);
    if (result.ok) {
      this.store.back();
    }
  }

  private num(text: string): number {
    const value = Number(text);
    return Number.isNaN(value) ? 0 : value;
  }

  private patch(index: number, field: string, value: string): void {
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
    } else {
      const nights = Number(value);
      next[index].stayNights = Number.isNaN(nights) ? 0 : nights;
    }
    this.segments = next;
  }

  private applyCity(name: string): void {
    const index = Number(this.cityTarget);
    const next = cloneSegments(this.segments);
    if (index >= 0 && index < next.length) {
      next[index].toCity = name;
      this.segments = next;
    }
    this.cityTarget = '';
  }
}
