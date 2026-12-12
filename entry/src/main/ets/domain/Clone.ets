import { Segment } from '../model/Types';
import { ExpenseLine } from '../model/Types';
import { MealDay } from '../model/Types';

export function cloneSegment(src: Segment): Segment {
  const item = new Segment();
  item.fromCity = src.fromCity;
  item.toCity = src.toCity;
  item.date = src.date;
  item.mode = src.mode;
  item.seat = src.seat;
  item.stayNights = src.stayNights;
  return item;
}

export function cloneSegments(list: Segment[]): Segment[] {
  const next: Segment[] = [];
  for (let i = 0; i < list.length; i++) {
    next.push(cloneSegment(list[i]));
  }
  return next;
}

export function cloneLine(src: ExpenseLine): ExpenseLine {
  const item = new ExpenseLine();
  item.id = src.id;
  item.kind = src.kind;
  item.date = src.date;
  item.city = src.city;
  item.seat = src.seat;
  item.nights = src.nights;
  item.amount = src.amount;
  item.approved = src.approved;
  item.over = src.over;
  item.overReason = src.overReason;
  item.cutReason = src.cutReason;
  item.invoiceNo = src.invoiceNo;
  item.invoiceCode = src.invoiceCode;
  item.invoiceDate = src.invoiceDate;
  item.buyer = src.buyer;
  item.seller = src.seller;
  item.fileName = src.fileName;
  return item;
}

export function cloneLines(list: ExpenseLine[]): ExpenseLine[] {
  const next: ExpenseLine[] = [];
  for (let i = 0; i < list.length; i++) {
    next.push(cloneLine(list[i]));
  }
  return next;
}

export function cloneMeal(src: MealDay): MealDay {
  const item = new MealDay();
  item.date = src.date;
  item.city = src.city;
  item.amount = src.amount;
  item.kept = src.kept;
  return item;
}

export function cloneMeals(list: MealDay[]): MealDay[] {
  const next: MealDay[] = [];
  for (let i = 0; i < list.length; i++) {
    next.push(cloneMeal(list[i]));
  }
  return next;
}
