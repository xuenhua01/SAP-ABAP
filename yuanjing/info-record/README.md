# 散件信息记录 ZCNMMR0035

`ZCNMMR0034` 把价格写入 `ZCNMMT0034`。`ZCNMMR0035` 读这张表，先除解密系数再加成，然后创建或更新标准采购信息记录。只使用函数 `ME_INFORECORD_MAINTAIN_MULTI`。不要再拆成 `ME_INFORECORD_MAINTAIN` 两步，也不要直接 `UPDATE` 信息记录表或条件表。

## 创建时函数怎么传

一次调用，六张表都要给：`T_EINA`、`T_EINAX`、`T_EINE`、`T_EINEX`、`COND_VALIDITY`、`CONDITION`。

创建时 `CONDITION-CHANGE_ID = 'I'`。下面这些漏一个，净价就进不去：

| 位置 | 字段 | 创建时给什么 |
| --- | --- | --- |
| `T_EINE`、`T_EINEX`、`COND_VALIDITY`、`CONDITION` | `EINE_INDX` | `01` |
| `COND_VALIDITY`、`CONDITION` | `SERIAL_ID` | 同一个临时号，程序里用 `1`。这两张表靠它串起来 |
| `CONDITION` | `COND_COUNT` | `01` |
| `CONDITION` | `COND_TYPE` | `PB00` |
| `CONDITION` | `COND_VALUE` | 加成后的净价 |
| `CONDITION` | `CURRENCY` | 货币 |
| `CONDITION` | `COND_P_UNT` | 价格单位 |
| `CONDITION` | `COND_UNIT` | 条件单位 |
| `CONDITION` | `NUMERATOR`、`DENOMINATOR` | `1`、`1` |
| `COND_VALIDITY` | `VALID_FROM`、`VALID_TO` | 运行日期所在月的 1 号和月末 |
| `COND_VALIDITY` | `PLANT` | 动力工厂 |
| `T_EINE` | `NET_PRICE`、`CURRENCY`、`PRICE_UNIT`、`ORDERPR_UN` | 与条件金额同一套值。前台净价看采购组织数据 |
| `T_EINEX` | 上面这些字段的标识 | `X` |

已有信息记录号时，两张标识结构都要给号，不能只给一位的 `X`：

- `MEWIEINAX_TY-INFO_RECN` = 信息记录号
- `MEWIEINEX_TY-INFO_RECN` = 同一个信息记录号

`INFO_REC` 是更新标识，有抬头或采购组织数据时给 `X`。`INFO_RECN` 才是 10 位的号。新建时号还没有，两处留空，函数返回后再从 `T_EINA-INFO_REC` 或 `EINA` 回写到 ALV。

成功后 `BAPI_TRANSACTION_COMMIT`，`WAIT = 'X'`。返回表里有 `A`、`E`、`X` 就回滚，不要提交。

## 更新时函数怎么传

工厂、物料、采购组织、供应商四项都能在 `EINA` / `EINE` 对上，才算更新。只更新工厂级 `A017` 的 `PB00`，采购组织级 `A018` 不要带进这次调用。

`CONDITION-CHANGE_ID = 'U'` 时：

- `SERIAL_ID` 等于这条 `A017-KNUMH`，有效期和条件两张表都给这个号
- `COND_COUNT` 等于 `KONP-KOPOS`
- `VALID_FROM`、`VALID_TO` 用这条条件原来的日期。这里改成新的月初月末，函数会去拆新期间，原来的金额不动
- `COND_VALUE` 给新金额，货币、价格单位、条件单位一起给
- `T_EINE-NET_PRICE` 同时给新金额

金额和当月有效期都没变时不要再调函数，状态写「已存在」。

## 报错日志不要 WRITE

`frm_log` 只 `INSERT ZCNMMT0034LOG`。不要在循环里 `WRITE` 每一条报错。

报错一多，屏幕清单写满，系统就停在清单上等人去翻页，后面的信息记录保存走不到。现象是调试进了写报错消息就出不来。合计只在 `frm_end` 打一行：成功多少、报错多少。

发邮件拆正文时，一行最多 255 个字符，用 `SHIFT lv_left LEFT BY 255 PLACES` 丢掉已写入的部分。不要写 `lv_left = lv_left+255`。变量如果是定长字符，这样赋值后长度不变，`WHILE strlen( lv_left ) > 255` 会一直转。
