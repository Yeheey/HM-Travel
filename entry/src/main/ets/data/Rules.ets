export class RuleConfig {
  static readonly amountDept: number = 3000;
  static readonly amountExec: number = 10000;
  static readonly dayDept: number = 3;
  static readonly deviation: number = 1.2;
  static readonly reimburseDays: number = 30;
  static readonly rejectRetryDays: number = 7;
  static readonly maxSpan: number = 30;
  static readonly reasonMin: number = 4;
  static readonly opinionMin: number = 5;
  static readonly overMin: number = 10;
  static readonly lockFails: number = 5;
  static readonly lockMs: number = 15 * 60 * 1000;
  static readonly maxBanks: number = 5;
  static readonly pageSize: number = 20;
  static readonly company: string = 'Demo科技有限公司';
}

export class RoleCode {
  static readonly employee: string = 'employee';
  static readonly manager: string = 'manager';
  static readonly deptHead: string = 'dept_head';
  static readonly executive: string = 'executive';
  static readonly finance: string = 'finance';
  static readonly cashier: string = 'cashier';
  static readonly admin: string = 'admin';
}
