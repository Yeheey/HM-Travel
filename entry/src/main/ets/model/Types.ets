export class NavFrame {
  name: string = 'tabs';
  docId: string = '';
}

export class CityInfo {
  name: string = '';
  province: string = '';
  tier: string = '';
}

export class User {
  id: string = '';
  staffNo: string = '';
  phone: string = '';
  name: string = '';
  password: string = '';
  department: string = '';
  job: string = '';
  level: string = '';
  city: string = '';
  province: string = '';
  managerId: string = '';
  deptHeadId: string = '';
  executiveId: string = '';
  roles: string[] = [];
  active: boolean = true;
}

export class BankAccount {
  id: string = '';
  userId: string = '';
  accountName: string = '';
  bank: string = '';
  branch: string = '';
  tail: string = '';
  isDefault: boolean = false;
  enabled: boolean = true;
}

export class Segment {
  fromCity: string = '';
  toCity: string = '';
  date: string = '';
  mode: string = '';
  seat: string = '';
  stayNights: number = 0;
}

export class Trip {
  id: string = '';
  no: string = '';
  applicantId: string = '';
  reason: string = '';
  companionIds: string[] = [];
  supplement: boolean = false;
  supplementReason: string = '';
  startDate: string = '';
  endDate: string = '';
  transport: number = 0;
  hotel: number = 0;
  localFee: number = 0;
  otherFee: number = 0;
  total: number = 0;
  manualTotal: boolean = false;
  mealEstimate: number = 0;
  status: string = 'draft';
  version: number = 1;
  urgent: boolean = false;
  overStandard: boolean = false;
  overReason: string = '';
  overItems: string[] = [];
  segments: Segment[] = [];
  statusBeforeChange: string = '';
  cancelPending: boolean = false;
  started: boolean = false;
  startNotified: boolean = false;
  endNotified: boolean = false;
  remind7: boolean = false;
  remind20: boolean = false;
  deadlineNotified: boolean = false;
  createdAt: string = '';
  updatedAt: string = '';
  rejectedAt: string = '';
}

export class ChangeDoc {
  id: string = '';
  no: string = '';
  tripId: string = '';
  applicantId: string = '';
  reason: string = '';
  status: string = 'pending';
  version: number = 1;
  startDate: string = '';
  endDate: string = '';
  total: number = 0;
  transport: number = 0;
  hotel: number = 0;
  localFee: number = 0;
  otherFee: number = 0;
  overStandard: boolean = false;
  overReason: string = '';
  overItems: string[] = [];
  segments: Segment[] = [];
  createdAt: string = '';
  updatedAt: string = '';
}

export class MealDay {
  date: string = '';
  city: string = '';
  amount: number = 0;
  kept: boolean = true;
}

export class ExpenseLine {
  id: string = '';
  kind: string = '';
  date: string = '';
  city: string = '';
  seat: string = '';
  nights: number = 0;
  amount: number = 0;
  approved: number = 0;
  over: boolean = false;
  overReason: string = '';
  cutReason: string = '';
  invoiceNo: string = '';
  invoiceCode: string = '';
  invoiceDate: string = '';
  buyer: string = '';
  seller: string = '';
  fileName: string = '';
}

export class Expense {
  id: string = '';
  no: string = '';
  applicantId: string = '';
  tripId: string = '';
  status: string = 'draft';
  rejectRole: string = '';
  version: number = 1;
  note: string = '';
  declareTotal: number = 0;
  approvedTotal: number = 0;
  mealAmount: number = 0;
  bankId: string = '';
  bankName: string = '';
  bankTail: string = '';
  accountName: string = '';
  payDate: string = '';
  paySerial: string = '';
  invoiceChecked: boolean = false;
  lines: ExpenseLine[] = [];
  meals: MealDay[] = [];
  createdAt: string = '';
  updatedAt: string = '';
  rejectedAt: string = '';
}

export class ApprovalTask {
  id: string = '';
  docType: string = '';
  docId: string = '';
  order: number = 0;
  nodeName: string = '';
  assigneeId: string = '';
  status: string = 'waiting';
  comment: string = '';
  actedAt: string = '';
  urgeDate: string = '';
  transferCount: number = 0;
  transferFrom: string = '';
}

export class ActionLog {
  id: string = '';
  docType: string = '';
  docId: string = '';
  userId: string = '';
  action: string = '';
  comment: string = '';
  time: string = '';
}

export class AppMessage {
  id: string = '';
  userId: string = '';
  title: string = '';
  body: string = '';
  docType: string = '';
  docId: string = '';
  read: boolean = false;
  time: string = '';
  category: string = '';
}

export class FeedbackNote {
  id: string = '';
  userId: string = '';
  content: string = '';
  time: string = '';
}

export class LoginGuard {
  account: string = '';
  fails: number = 0;
  lockedUntil: number = 0;
}

export class ChainNode {
  nodeName: string = '';
  userId: string = '';
  userName: string = '';
}

export class CheckResult {
  ok: boolean = true;
  message: string = '';
  dataId: string = '';
  over: boolean = false;
  overItems: string[] = [];
  nodes: ChainNode[] = [];
  extra: number = 0;
}

export class DemoAccount {
  roleName: string = '';
  name: string = '';
  staffNo: string = '';
  phone: string = '';
  password: string = '';
  department: string = '';
  note: string = '';
}
