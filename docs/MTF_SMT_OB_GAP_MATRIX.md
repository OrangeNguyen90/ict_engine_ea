# Ma trận MTF / SMT / Strong OB — hiện trạng, cách dùng và lộ trình hoàn thiện

**Rà soát nền: 26/11/2026; bổ sung so sánh chart, chẩn đoán EURUSD và bản vá hiển thị: 27/11/2026.** Đối chiếu mã nguồn trong workspace, báo cáo kiểm tra hiện có, profile chart đã lưu, payload runtime và tài liệu chính thức của MQL5. Hai EA quyết định đang dùng phiên bản nguồn **1.11**; Auto Trader **1.31**. Đây là tài liệu hướng dẫn và đối chiếu kỹ thuật, không phải báo cáo hiệu quả giao dịch.

> **Kết luận hiện tại:** mapper ba khung, Dynamic SMT, Strong OB, snapshot dùng chung và lịch sử tín hiệu xác nhận đã có trong nhánh Smart. DecisionSupport vẫn có đường legacy/range riêng. Tiếp tục ngày **09/12/2026**: fixture spacing/native display đã chạy qua core runner, **718/718 PASS**; 30/30 chương trình compile sạch theo log ngày 04/12. Chưa đủ để nghiệm thu runtime MT5, hình ảnh chart hoặc lợi nhuận sau chi phí.

## Mục lục và cách đọc

| Nhu cầu | Đọc phần |
| --- | --- |
| Muốn sử dụng ngay, biết đọc gì trước | [2. Bắt đầu và quy trình đọc chart](#bat-dau) |
| Muốn biết phần nào đã có, phần nào còn thiếu | [1. Hiện trạng và ma trận](#tong-quan) |
| Muốn hiểu cơ chế phân tích | [3. Kiến trúc](#kien-truc), [4. MTF](#mtf), [5. SMT](#smt), [6. Strong OB](#ob) |
| Muốn hiểu sweep, sweep lần hai và xác suất | [7. Liquidity, sweep và ML/DL](#liquidity) |
| Muốn biết khi nào BUY/SELL được xác nhận | [8. Quyết định, lịch sử và rủi ro](#quyet-dinh) |
| Muốn chỉnh Inputs hoặc tìm nguyên nhân không có tín hiệu | [9. Cấu hình](#cau-hinh), [10. Xử lý sự cố](#xu-ly-su-co) |
| Muốn đồng bộ hai chart XAUUSD H1 theo ảnh mẫu | [9.4. So sánh và preset theo ảnh ngày 27/11](#cau-hinh-anh-xauusd-h1) |
| EURUSD đã gắn EA nhưng ít thông tin hơn XAUUSD | [10.1. Chẩn đoán và xử lý EURUSD H1](#eurusd-h1-thieu-hien-thi) |
| Muốn kiểm chứng hoặc tiếp tục phát triển | [11. Nghiệm thu](#kiem-chung), [12. Lộ trình](#lo-trinh) |
| Muốn tra cứu nguồn và các lần bàn giao | [13. Tài liệu và lịch sử](#tai-lieu-lich-su) |

<a id="tong-quan"></a>

## 1. Hiện trạng và ma trận yêu cầu

### 1.1. Đọc đúng mức độ hoàn thành

Tài liệu dùng các mức bằng chứng sau; một tính năng có thể đồng thời có mã, có fixture đạt và vẫn chưa được nghiệm thu trên MT5.

| Nhãn | Ý nghĩa | Chưa chứng minh được |
| --- | --- | --- |
| **CÓ MÃ** | Đã tìm thấy logic và đường gọi trong nguồn được rà soát | Chạy đúng với mọi broker, mọi cấu hình |
| **CORE PASS** | Các hàm MQL thuần liên quan có fixture chạy qua adapter C# | API terminal, giao dịch, đồng bộ thật và renderer |
| **COMPILE PASS** | Log MetaEditor ghi 0 lỗi, 0 cảnh báo cho lần build được chỉ rõ | Assertion đã chạy hoặc binary đang được chart sử dụng |
| **MT5 CHƯA NGHIỆM THU** | Thiếu bằng chứng runtime/ảnh/đối chiếu đầy đủ cho yêu cầu đó | Không được suy ra PASS từ compile hoặc ảnh cũ |
| **MỘT PHẦN** | Đã có thành phần nhưng còn thiếu phạm vi hoặc kiểm chứng cụ thể | Hoàn thành toàn bộ yêu cầu |
| **ĐỀ XUẤT** | Hướng nghiên cứu hoặc việc tiếp theo | Chưa phải tính năng đã phát hành |

**Thứ tự đối chiếu:** mã nguồn hiện tại quyết định hành vi được mô tả; log/báo cáo có ngày, phạm vi và hash quyết định mức kiểm chứng. Báo cáo bàn giao cũ chỉ mô tả phiên bản tại thời điểm của nó. Không dùng số fixture của ngày trước làm số hiện tại, không cộng các tổng fixture qua từng phiên bản.

### 1.2. Ma trận hiện tại theo các mục audit 0–18

| Mục | Nội dung | Hiện trạng trong mã | Khoảng trống hoặc điều kiện nghiệm thu còn lại |
| --- | --- | --- | --- |
| 0 | Tận dụng EA hiện có, giữ quyền giao dịch tách biệt | Smart include trực tiếp DecisionSupport với nhánh biên dịch unified; auto-entry thuộc EA Auto Trader riêng | Xác minh cấu hình thực đang nạp; không suy quyền giao dịch từ tên EA |
| 1 | Nguồn, công cụ và baseline | Có Git, runner, fixture và log MetaEditor; core ngày 02/12 đạt 687/687; core ngày 09/12 đạt 718/718; 30 log compile ngày 04/12 sạch cho phần sweep display | Core chạy bằng adapter C#; Verify toàn bộ vẫn mang ngày 09/11 |
| 2 | Mapper LTF/MTF/HTF | AUTO đầy đủ các period được hỗ trợ; override riêng từng tầng; kiểm tra thứ tự khung | W1/MN1 chỉ có hai/một tầng; không đủ ba tầng để xác nhận giao dịch |
| 3 | Snapshot ba tầng | Mỗi tầng có structure, thời điểm đóng, FVG/BPR và trạng thái; lấy dữ liệu theo `asof` | Cần chứng minh parity runtime giữa producer và consumer; nhánh legacy không mặc nhiên tương đương |
| 4 | Dynamic SMT | Hai peer độc lập, relation riêng, timestamp/pivot, AUTO/MANUAL/OFF | Cần dữ liệu broker đúng tên, đồng bộ và tương quan hợp lệ; kiểm tra peer mất/kết nối lại |
| 5 | SMT lịch sử và cửa sổ | Detection theo TF nguồn; display theo nến chart; AUTO thêm chart TF nếu chưa có; journal SMT có payload | Nghiệm thu biên 60 nến, restart và lỗi journal trên MT5 |
| 6 | Nhận diện Strong OB | Nhóm nến ngược chiều, ATR, displacement, phá cấu trúc và FVG tùy chọn | Cần đối chiếu mẫu broker hai chiều, nguồn TF, biên zone và thời điểm xác nhận |
| 7 | Điểm và điều kiện bắt buộc của OB | Bảy thành phần tổng 100; reversal/continuation có gate riêng; SMT nằm ngoài điểm OB | Điểm cao không thay gate; cần kiểm tra độ hữu ích ngoài mẫu, không gọi là xác suất thắng |
| 8 | Vòng đời OB | Touch theo lần tiếp xúc, partial/mitigated/invalidated/expired; giữ điểm xác nhận và điểm hiện tại riêng | Restart/replay và kết quả giữa các consumer cần nghiệm thu runtime |
| 9 | OB và overlay đa khung | ID ổn định; nhiều zone; bounds FULL/BODY/HYBRID; filter TF và giới hạn hiển thị | Mặc định lọc zone theo chart TF; có thể không vẽ mọi zone đang được phân tích |
| 10 | MTF + SMT + OB → quyết định | Smart có adapter thống nhất, gate ba tầng, trigger, target và risk | DecisionSupport legacy/range vẫn khác đường; chưa có ba state machine breakout độc lập theo TF |
| 11 | Dashboard và indicator | Dashboard phân tích chung; ma trận tối đa 12 PD Array và DNN đồng bộ; EA có lịch sử sweep chart/HTF riêng và khoảng #1–#N; indicator ưu tiên snapshot EA; bảng rủi ro có 5 mục chính | Cần nghiệm thu bố cục, tooltip và tránh vẽ trùng. Lịch sử swing-pool bổ sung chỉ thuộc EA, không truyền qua indicator/journal native |
| 12 | Inputs và tương thích | Có bộ Inputs unified, Inputs cũ và kiểm tra cấu hình | Inputs lưu trên chart/preset cũ không tự cập nhật; xem thứ tự ưu tiên tại phần 9 |
| 13 | Cache và dùng chung nguồn | Cache theo timeframe; tái sử dụng series; cập nhật theo nến đóng và retry có giới hạn | Chưa có benchmark tải CPU/RAM/độ trễ trên bộ chart thực của người dùng |
| 14 | As-of, lịch sử và chống dùng tương lai | Lấy closed prefix; MN1 theo tháng lịch; tín hiệu đã xác nhận giữ bất biến; WATCH có thể đánh giá lại | Cần replay prefix, restart, kiểm tra lịch sử broker sửa lại và thời điểm quan sát thực |
| 15 | Lot, RR, bảo vệ và ngân sách | Target 0,25%; trần mỗi lệnh 3%, ngày 6%, tổng đồng thời mặc định 3%; có pending và chi phí | Chưa có latch Equity đầu ngày bền vững; chưa nghiệm thu gate mới bằng broker/demo |
| 16 | Tích hợp Phase A–F | A–E đã có phần triển khai quan trọng trong nhánh Smart | Không còn mô tả A–E là chưa triển khai; Phase F vẫn cần nghiệm thu vận hành đầy đủ |
| 17 | Kiểm thử và backtest | Core 718/718 ngày 09/12; 30/30 log compile ngày 04/12 sạch; fixture spacing/native display đã được thực thi | Core chạy bằng adapter C#; compile không thực thi assertion MQL. Chưa có nghiệm thu Tester, visual đa symbol và hiệu quả sau phí |
| 18 | Tài liệu và khả năng truy vết | Tài liệu này tập trung hiện trạng, hướng dẫn, nguồn và việc còn lại | Một số tài liệu cũ còn mô tả 12 dòng hoặc hành vi WATCH cũ; xem phần 13 trước khi áp dụng |

Nguồn chính: [mapper](../Include/ICTTimeframeMapper.mqh), [phân tích unified](../Include/ICTUnifiedAnalysis.mqh), [Dynamic SMT](../Include/ICTDynamicSMT.mqh), [Strong OB](../Include/ICTStrongOrderBlock.mqh), [adapter quyết định](../Include/ICTUnifiedDecisionAdapter.mqh), [kết quả tín hiệu](../Include/ICTSignalResult.mqh), [renderer rủi ro](../Include/ICTPositionRiskRenderer.mqh).

<a id="bat-dau"></a>

## 2. Bắt đầu và quy trình đọc chart

### 2.1. Chọn đúng thành phần

| Thành phần | Vai trò | Cách sử dụng trong phạm vi tài liệu |
| --- | --- | --- |
| [ICTSmartDecisionEngineEA](../Experts/ICTSmartDecisionEngineEA.mq5) | Nhánh phân tích unified MTF/SMT/Strong OB và journal xác nhận | Điểm vào để đối chiếu đầy đủ ma trận này |
| [ICTDecisionSupportEA](../Experts/ICTDecisionSupportEA.mq5) | Phân tích legacy hoặc range; dùng chung nhiều module hiển thị/ML/risk | Phân biệt kết quả với Smart; không gộp thống kê chỉ vì hai EA cùng phiên bản |
| [SmartRiskDashboard](../Indicators/SmartRiskDashboard.mq5) | Hiển thị; ưu tiên snapshot hợp lệ của EA cùng chart | Khi không có producer, có thể phân tích độc lập nhưng không tự cấp xác nhận giao dịch từ indicator |
| [ICTAutoTraderEA](../Experts/ICTAutoTraderEA.mq5) | Thực thi riêng khi các quyền và gate được bật | `Enable_Auto_Entry=false` mặc định; không cần bật để đọc chart |
| [RiskProtectionEA](../Experts/RiskProtectionEA.mq5) / [EASmartRiskManagerPro](../Experts/EASmartRiskManagerPro.mq5) | Controller bảo vệ tài khoản | Hai điểm vào dùng chung controller; chọn một controller cho cùng tài khoản |

### 2.2. Quy trình thiết lập quan sát

1. Xác định đúng EA, phiên bản, symbol broker và chart đang dùng. Nếu cập nhật binary, đối chiếu build và nạp lại EA; file nằm trong workspace chưa chứng minh terminal đã sử dụng nó.
2. Với cấu hình mẫu Smart trên M5, giữ AUTO: **LTF M5 → MTF H1 → HTF D1**. Chờ đủ lịch sử cả ba khung và các peer; mở chart peer để kiểm tra khi báo thiếu dữ liệu.
3. Giữ SMT AUTO trước; nếu broker không có tên phù hợp, chuyển sang symbol MANUAL chính xác. Để SMT tùy chọn hay bắt buộc là quyết định riêng, không phụ thuộc nút ẩn/hiện hình vẽ.
4. Đọc nhóm **Bối cảnh đa khung** trước, tiếp đến trạng thái quyết định và lý do, sau đó liquidity/SMT/OB. Chỉ xem Entry/SL/TP là kế hoạch hiện hành khi gate và kiểm tra rủi ro còn đạt.
5. Kiểm tra bảng rủi ro bên phải: bảo vệ, P/L mở, rủi ro SL + chờ, P/L ngày và vị thế rủi ro nhất. Rê chuột để xem thông tin từng vé, RR và các chi tiết được giữ trong tooltip.
6. Nếu chưa có tín hiệu, dùng [bảng xử lý sự cố](#xu-ly-su-co). Trạng thái chờ là một kết quả hợp lệ khi dữ liệu hoặc điều kiện chưa đủ.

### 2.3. Nhận diện đúng loại nhãn và mũi tên

| Hiển thị | Nó nói điều gì? | Cách dùng |
| --- | --- | --- |
| `NO_TRADE`, `WATCH_BUY`, `WATCH_SELL` | Chưa đạt đủ điều kiện xác nhận native | Đọc lý do gate đang thiếu |
| `BUY_CONFIRMED`, `SELL_CONFIRMED` | Smart đã ghi nhận tín hiệu qua gate tại nến liên quan | Kiểm tra lại trạng thái hiện tại và risk; không suy ra đã có lệnh khớp |
| Mũi tên sweep BSL/SSL | Sự kiện xuyên mức rồi đóng reclaim; hướng phản ứng dự kiến sau sự kiện | Đọc pool, TF nguồn, nến quét và thời điểm xác nhận; chưa phải BUY/SELL xác nhận |
| `SWEEP #2` kèm trạng thái | Số thứ tự sự kiện; chỉ `CONFIRMED` mới là sweep đã xác nhận, `CANDIDATE` còn chờ reclaim | Đọc cùng pool/side và khoảng cách thời gian; không phải xác suất sweep tiếp theo |
| `PHÂN TÍCH SỚM MUA/BÁN`, badge DL | Đồng thuận tham khảo, có thể xuất hiện trước khi MTF native đồng thuận | Phân biệt nhãn tham khảo và lý do DNN được/không được sử dụng |
| `BSL trước / SSL trước / chưa chạm` | Dự báo first-touch trong horizon riêng khi model qua gate | Không chuyển tỷ lệ này thành xác suất TP trước SL |

Một tín hiệu lịch sử vẫn có thể giữ mũi tên trong khi kế hoạch hiện tại bị chặn do spread, quote, bảo vệ hoặc tài khoản thay đổi. Đọc đồng thời **bản ghi lịch sử** và **trạng thái thực thi hiện tại**.

<a id="kien-truc"></a>

## 3. Kiến trúc và thuật ngữ cần biết

### 3.1. Đường dữ liệu của nhánh Smart

```mermaid
flowchart TD
    A[Symbol và Inputs] --> B[Mapper LTF / MTF / HTF]
    B --> C[Dữ liệu đóng theo asof và cache TF]
    C --> D[Structure / FVG / BPR theo tầng]
    C --> E[Dynamic SMT theo peer và TF]
    C --> F[Strong OB và vòng đời]
    D --> G[Snapshot unified]
    E --> G
    F --> G
    G --> H[Adapter quyết định + Range / Legacy core]
    I[Quote / Chi phí / Tài khoản / Bảo vệ] --> H
    H --> J[SignalResult + Journal xác nhận]
    J --> K[Dashboard / Chart / Alert / Bridge]
    G --> L[ML-DL và phân tích sớm tham khảo]
```

Nhánh tham khảo có thể đưa ra phân tích khi gate native chưa đạt; nó không tự thay quyết định native hoặc cấp quyền giao dịch. Indicator kiểm tra snapshot dùng chung trước; khi publication đang dở nhưng producer còn mới, indicator không dựng một tín hiệu thay thế độc lập.

Nguồn kiến trúc: [EA dùng chung](../Experts/ICTDecisionSupportEA.mq5), [snapshot/cache](../Include/ICTUnifiedAnalysis.mqh), [bridge](../Include/ICTUnifiedBridge.mqh), [indicator consumer](../Indicators/SmartRiskDashboard.mq5).

### 3.2. Thuật ngữ

| Thuật ngữ | Nghĩa trong dự án |
| --- | --- |
| Chart TF / LTF / MTF / HTF | Khung chart đang mở / khung trigger / khung setup / khung bối cảnh; chart TF có thể khác LTF khi override |
| Bias / Peer / Zone | Thiên hướng tăng/giảm của cấu trúc / mã đối chiếu SMT / vùng giá có biên trên và dưới |
| `asof` | Mốc dữ liệu được phép biết, thường là thời điểm đóng nến LTF gần nhất |
| Source TF / Event TF | Khung sinh ra pool/zone / khung quan sát hành vi giá với pool đó |
| Swing đã xác nhận | Pivot đã có đủ số nến bên phải; chỉ có hiệu lực sau thời điểm xác nhận |
| BOS / MSS | Phá cấu trúc theo quy tắc detector / chuyển cấu trúc cần ngữ cảnh trước đó phù hợp |
| BSL / SSL | Mức thanh khoản suy luận phía đỉnh / phía đáy; không phải số lượng lệnh thật được quan sát |
| IRL / ERL | Pool bên trong dealing range / tại biên hoặc ngoài range |
| OB / FVG / BPR | Vùng Order Block / khoảng mất cân bằng ba nến / vùng giao nhau của FVG đối hướng |
| Displacement / Reclaim / Retest | Nhịp dịch chuyển đủ mạnh / đóng trở lại phía trong mức / quay lại kiểm tra vùng hoặc mức đã phá |
| Gate / Score / RR ròng | Điều kiện bắt buộc / điểm bằng chứng / tỷ lệ lợi nhuận dự kiến trên rủi ro sau chi phí |
| Native / Advisory / Shadow | Logic quyết định hiện hữu / thông tin tham khảo / ghi dự báo thử nghiệm mà chưa tác động giao dịch |
| Journal / Bridge / Parity | Nhật ký lưu để phục hồi / kênh chia sẻ snapshot / mức khớp giữa các thành phần khi dùng cùng dữ liệu |
| Horizon / Warm-up | Số nến theo dõi về phía trước / phần lịch sử cần trước cửa sổ đánh giá để tính feature hoặc tương quan |
| Calibration / Prior / Brier | Hiệu chỉnh xác suất / đối chứng theo tần suất lớp / sai số xác suất, thấp hơn là tốt hơn trên cùng tập mẫu |
| Cohort / Holdout / Walk-forward | Tập mẫu cùng điều kiện / tập cuối để dành / nhiều lần học từ quá khứ rồi đánh giá giai đoạn tiếp theo |
| Purge / Censoring | Loại mẫu có thời gian nhãn chồng sang tập đánh giá / ghi nhận chưa quan sát đủ để biết kết quả |

OHLC và tick volume không cho phép kết luận trực tiếp rằng tổ chức đã đặt lệnh tại OB hoặc BSL/SSL. Cấu trúc `MqlRates` tách riêng tick volume và real trade volume; các nhãn trong dự án là diễn giải thuật toán từ dữ liệu giá. [MQL5 — MqlRates](https://www.mql5.com/en/docs/constants/structures/mqlrates).

<a id="mtf"></a>

## 4. MTF: ba tầng, thời điểm dữ liệu và cửa sổ

### 4.1. Bản đồ AUTO hiện tại

| Chart / LTF khi không override | MTF | HTF | Xác nhận native ba tầng |
| --- | --- | --- | --- |
| M1, M2, M3, M4 | M15 | H4 | Có thể, nếu đủ dữ liệu và các gate |
| M5, M6, M10, M12, M15, M20 | H1 | D1 | Có thể |
| M30, H1 | H4 | D1 | Có thể |
| H2, H3 | H4 | W1 | Có thể |
| H4, H6, H8, H12 | D1 | W1 | Có thể |
| D1 | W1 | MN1 | Có thể; phải dùng tháng lịch |
| W1 | MN1 | N/A | Không đủ ba tầng |
| MN1 | N/A | N/A | Không đủ ba tầng |

Nguồn: [ICTMapTimeframes và ICTResolveTimeframes](../Include/ICTTimeframeMapper.mqh). Đây là bảng ánh xạ thiết kế của dự án, chưa phải kết luận rằng tổ hợp nào có hiệu quả giao dịch cao nhất.

### 4.2. Thứ tự ưu tiên và tầng thiếu

- `LTFOverride=PERIOD_CURRENT` giữ LTF theo chart. Khi đặt LTF khác, bảng AUTO được áp trên LTF đã chọn.
- AUTO có hiệu lực khi **đồng thời** `AutoTimeframeMapping=true` và `MTF_Mode=ICT_MTF_AUTO`.
- Override mới `MTFOverride`, `HTFOverride` ưu tiên khi khác `PERIOD_CURRENT`. Trong AUTO, `PERIOD_CURRENT` giữ tầng được map. Khi đi vào MANUAL, giá trị mới còn trống được lấy từ `MTF_Override`, `HTF_Override` cũ.
- MANUAL phải thỏa **LTF < MTF < HTF**. Không dùng hai tầng trùng nhau hoặc đảo thứ tự.
- Trong kết quả mapper, `PERIOD_CURRENT` ở tầng vắng mặt là ký hiệu N/A. Không lấy nó làm lệnh đọc ngầm chart TF để giả lập tầng còn thiếu.
- W1/MN1 được phép hiển thị bối cảnh giảm tầng; gate xác nhận vẫn yêu cầu đủ ba tầng.

### 4.3. Hợp đồng thời gian và chống dùng dữ liệu tương lai

Mọi dữ liệu đưa vào snapshot phải có **thời điểm đóng không muộn hơn `asof`**. Nến chứa `asof` nhưng chưa đóng không được dùng như nến hoàn tất. Thời điểm pivot hình thành khác thời điểm pivot đủ điều kiện xác nhận; vùng vẽ kéo về nến hình thành không có nghĩa thuật toán đã biết vùng tại nến đó.

Ví dụ, tại **10:35 giờ broker**, Smart M5/H1/D1 dùng nến M5 10:30–10:35 và H1 đã đóng gần nhất 09:00–10:00. H1 10:00–11:00 chưa được dùng toàn bộ. Không dùng múi giờ máy tính để tự thay ngày giao dịch của broker.

[ICTBarSnapshot](../Include/ICTBarSnapshot.mqh) xử lý MN1 bằng tháng lịch; không giả định tháng luôn có 30 ngày. `CopyRates` chọn theo thời điểm mở nến, nên việc gọi API với `asof` chưa đủ chứng minh nến đã đóng; cần lọc close time. [MQL5 — CopyRates](https://www.mql5.com/en/docs/series/copyrates).

### 4.4. Các con số “60 nến” là những phạm vi khác nhau

| Input / phạm vi | Mặc định | Đếm theo gì? |
| --- | ---: | --- |
| `Context_Lookback_Bars` | 60 | Nến của từng TF để phân tích bối cảnh unified |
| `SMT_Detection_Lookback_Bars` | 60 | Cửa sổ phát hiện SMT theo mỗi TF nguồn, ngoài phần warm-up |
| `SMT_Display_Lookback_Bars` | 60 | Nến **chart** đã đóng tính tới `asof`; lọc theo thời điểm xác nhận SMT |
| `SignalHistoryClosedBars` | 60 | Nến **LTF** cho retention/hiển thị tín hiệu native đã ghi nhận |
| `Analysis_History_Bars` | 60 | Số nến tối đa dựng phân tích sớm sau cutoff của model |
| `ML_Statistics_Replay_Reserve_Bars` | 64 | Nến giữ ngoài train/calibration/test để replay tham khảo |

Không dùng 60 nến đang nhìn trên màn hình thay cho cửa sổ dữ liệu. Với mặc định SMT relation AUTO, code yêu cầu khoảng **194 nến mỗi TF nguồn**: `60 + 2×60 + 2 + 2 + 10`, chưa tính nhu cầu riêng của module khác. Nạp đúng 60 nến tổng cộng chưa đủ để có SMT.

<a id="smt"></a>

## 5. Dynamic SMT: symbol, relation, TF và lịch sử

### 5.1. Ba lựa chọn cấu hình độc lập

| Trục cấu hình | Inputs | Ý nghĩa |
| --- | --- | --- |
| Chọn peer | `SMTMode`, `SMTSymbol1/2`, mode riêng từng comparator | AUTO chọn ứng viên có thật; MANUAL dùng tên broker; OFF tắt SMT |
| Chọn TF | `SMT_Timeframe_Mode`, `SMT_ManualTimeframe` | Chọn tập TF phân tích; không đồng nghĩa chọn peer tự động hay thủ công |
| Có bắt buộc cho xác nhận? | `SMTRequiredForConfirmation`, `Mandatory_SMT` | Trong nhánh Smart, một trong hai bật thì SMT trở thành gate bắt buộc |

`SMT_Timeframe_Mode=AUTO_ALL` lấy LTF/MTF/HTF. Các mode `AUTO_LTF`, `AUTO_MTF`, `AUTO_HTF` chọn tier tương ứng. **Mọi mode AUTO còn bổ sung chart TF nếu chưa nằm trong tập đã chọn**; chỉ `SMT_MANUAL` ghim vào TF thủ công duy nhất. Vì vậy AUTO_MTF không nhất thiết chỉ có đúng một nguồn TF.

Ví dụ chart M15 nhưng `LTFOverride=M5`, MTF H1 và HTF D1: AUTO_ALL có **M5, H1, D1, M15**; không tính trùng khi chart TF đã thuộc một tier. `SMT_ShowLTF/MTF/HTF/CurrentChart` điều khiển hình vẽ, không thay tập bằng chứng được dùng để quyết định.

Nguồn: [ICTSMTTimeframes](../Include/ICTDynamicSMT.mqh), [Inputs và cấu hình](../Include/ICTUnifiedInputs.mqh), [renderer SMT](../Include/ICTUnifiedRenderer.mqh).

### 5.2. Peer AUTO và relation

| Symbol nền trong pair map mặc định | Peer 1 ứng viên | Peer 2 ứng viên |
| --- | --- | --- |
| EURUSD | GBPUSD | DXY |
| GBPUSD | EURUSD | DXY |
| XAUUSD | XAGUSD | DXY |
| XAGUSD | XAUUSD | DXY |
| ES | NQ | YM |
| NQ | ES | YM |
| Mã không khớp, US30/USTEC hoặc mã hợp đồng broker riêng | Cấu hình MANUAL hoặc sửa pair map | Không tự suy tên tương đương |

Danh sách này chỉ tạo **ứng viên**. Code kiểm tra symbol thực, hỗ trợ cùng prefix/suffix đã biết và tên base chính xác; không bịa DXY hoặc đoán mã futures từ substring tùy ý.

Thứ tự tên nhập tay: **`SMTSymbol1/2` → `SMT_Comparator1/2_Symbol` → `Comparison_Symbol_1/2` cũ → ứng viên AUTO** nếu slot còn cho phép. `SMT_SLOT_DISABLED` tắt riêng một peer. Cờ `Auto_Suggest_SMT_Symbols`, `SMT_1_Auto`, `SMT_2_Auto` cũ có thể tắt slot AUTO khi chưa nhập tên; xem [hàm cấu hình](../Include/ICTUnifiedInputs.mqh).

`SMT_Peer1_Relation` và `SMT_Peer2_Relation` chọn `SMT_AUTO`, `SMT_POSITIVE` hoặc `SMT_NEGATIVE` riêng từng peer. Giá trị AUTO kế thừa `SMT_Relation_Mode`; với mặc định tất cả AUTO, relation được xác định từ **hai cửa sổ tương quan**, mỗi cửa sổ 60 mẫu, cùng dấu và cùng đạt `|rho| >= 0,60`. Relation đặt tay không miễn điều kiện dữ liệu, timestamp hoặc xác nhận pivot.

### 5.3. Diễn giải phân kỳ và trạng thái

Ví dụ sau minh họa nhánh symbol chính tạo cực trị; detector còn có trường hợp cực trị bắt đầu từ comparator và quy đổi hướng về symbol chính.

| Relation | Minh họa bullish trên symbol chính | Minh họa bearish trên symbol chính |
| --- | --- | --- |
| Thuận chiều | Chính tạo đáy thấp hơn, peer không xác nhận đáy thấp hơn | Chính tạo đỉnh cao hơn, peer không xác nhận đỉnh cao hơn |
| Nghịch chiều | Chính tạo đáy thấp hơn, peer không xác nhận đỉnh cao hơn tương ứng | Chính tạo đỉnh cao hơn, peer không xác nhận đáy thấp hơn tương ứng |

Các so sánh dùng dung sai tick, pivot đã xác nhận và giới hạn lệch thời gian; không chỉ nối hai điểm trông giống nhau trên chart. Mặc định pivot trái/phải **2/2**, lệch pivot tối đa **3 nến**, dung sai giá **1 tick**.

| Trạng thái peer | Cách hiểu |
| --- | --- |
| `N/A` | Thiếu peer, lịch sử, đồng bộ hoặc relation chưa hợp lệ; không được coi là xác nhận không có phân kỳ |
| `NONE` | Dữ liệu đủ nhưng không có phân kỳ còn hiệu lực; cũng cần đọc reason để phát hiện xung đột hai hướng |
| `BULLISH`, `BEARISH` | Có bằng chứng phân kỳ còn hiệu lực theo hướng đó |
| `SMT_CONFLICT` trong reason | Đồng thời có bằng chứng sống hai hướng; không được dùng như sự đồng thuận |

Readiness được giữ **riêng cho từng peer và TF**. Peer 2 thiếu dữ liệu không xóa dữ liệu peer 1. Nếu SMT là bắt buộc, hàm đồng thuận cần ít nhất một bằng chứng cùng hướng và không có bằng chứng ngược hướng/xung đột hợp lệ trong các layer; không bắt buộc cả hai peer đều có tín hiệu.

### 5.4. Lịch sử và rủi ro dữ liệu

SMT replay xác định relation ở từng prefix đã đóng. Timestamp xác nhận được giữ theo lần đầu đạt điều kiện; prefix đầu chỉ là context do có thể thiếu phần lịch sử trước nó. Event invalidated/expired không còn đóng góp như bằng chứng sống, dù metadata lịch sử có thể còn để giải thích.

Journal không phục hồi được có thể làm snapshot unified mất hợp lệ **ngay cả khi SMT không bắt buộc**. “SMT tùy chọn” chỉ bỏ veto về đồng thuận; không tự bỏ lỗi toàn vẹn dữ liệu/journal. Cần giữ bản sao journal để điều tra trước khi sửa hoặc tái tạo.

Việc lịch sử từng có sẵn không bảo đảm API luôn đọc được ngay lúc này. MQL5 khuyến nghị thử lại theo event khi dữ liệu chưa đồng bộ; không dùng vòng chờ chặn xử lý hoặc điền giá giả. [MQL5 — Organizing Data Access](https://www.mql5.com/en/docs/series/timeseries_access).

<a id="ob"></a>

## 6. Strong Order Block: phát hiện, điểm và vòng đời

### 6.1. Một OB được xác nhận như thế nào?

[Detector Strong OB](../Include/ICTStrongOrderBlock.mqh) tìm nhóm nến ngược trước nhịp displacement. Mặc định nhóm tối đa **3 nến liên tiếp**, cửa sổ xác nhận **3 nến**, thân displacement ít nhất **1,2× ATR quá khứ**, tỷ lệ thân/range ít nhất **0,60**, overlap/range không quá **0,80**. Nến xác nhận phải đóng phá swing theo hướng phù hợp; không chỉ chạm swing bằng râu.

| Loại setup | Gate bắt buộc để được xếp STRONG |
| --- | --- |
| Reversal | Zone có biên hợp lệ + displacement + phá cấu trúc + sweep |
| Continuation | Zone hợp lệ + displacement + BOS + `OB_AllowContinuation=true` + HTF cùng hướng |
| FVG bắt buộc | Nếu `OB_RequireFVG=true`, cả hai loại còn phải có FVG đạt điều kiện |

Mặc định `OB_RequireFVG=false`: FVG cộng điểm nhưng không phải gate bắt buộc. Tên “reversal MSS/BOS” trong mô tả OB không thay điều kiện MSS cụ thể của setup vào lệnh hoặc lớp sweep focus. Gate MTF/HTF/risk của quyết định vẫn được kiểm tra riêng.

### 6.2. Bảy tiêu chí, tổng 100 điểm

| Bằng chứng tại xác nhận | Input trọng số | Điểm mặc định |
| --- | --- | ---: |
| Liquidity sweep | `OB_Weight_Sweep` | 20 |
| Displacement | `OB_Weight_Displacement` | 20 |
| Phá cấu trúc | `OB_Weight_Structure` | 15 |
| FVG | `OB_Weight_FVG` | 15 |
| HTF cùng hướng | `OB_Weight_HTF` | 15 |
| Premium/discount phù hợp | `OB_Weight_PremiumDiscount` | 10 |
| Freshness | `OB_Weight_Freshness` | 5 |
| **Tổng** | Phải đúng 100 khi cấu hình | **100** |

Ngưỡng mặc định: STRONG từ **80** và đạt hard gates; MODERATE từ **60** khi chưa được xếp STRONG; dưới đó WEAK. **SMT không nằm trong bảy thành phần này.** Không cộng SMT vào điểm OB rồi lại cộng lần nữa như cùng một bằng chứng trong confluence.

Phải đọc riêng:

- **`confirmation_score`, `confirmation_grade`:** bằng chứng tại lúc xác nhận; không tăng theo dữ liệu HTF hoặc sweep xuất hiện về sau.
- **`current_context_score`, `grade`, `life`:** chất lượng và khả năng dùng hiện tại, có thể giảm khi zone bị chạm hoặc hết hiệu lực.

Với zone chưa kết thúc vòng đời, công thức trong mã là:

```text
current_score = max(0,
    confirmation_score
    - (freshness_points nếu touch_count > 0)
    - OB_TouchPenalty × max(0, touch_count - 1))
```

Mặc định lần chạm đầu mất 5 điểm freshness; mỗi lần tiếp xúc độc lập tiếp theo trừ thêm 5, nếu zone chưa đạt trạng thái kết thúc vòng đời. Zone đã chạm **không còn grade STRONG**, kể cả điểm hiện tại vẫn >=80. Ví dụ OB xác nhận 100 điểm, chạm nông lần đầu còn 95 điểm nhưng grade hiện tại là MODERATE. Zone mitigated/invalidated/expired có điểm hiện tại 0; điểm xác nhận gốc vẫn để truy vết.

### 6.3. Biên zone và lifecycle

| Cấu hình bounds | Cách lấy biên |
| --- | --- |
| `SRMP_OB_FULL` | Thấp nhất/cao nhất của cả nhóm nến, gồm râu |
| `SRMP_OB_BODY` | Thấp nhất/cao nhất của các thân nến trong nhóm |
| `SRMP_OB_HYBRID` — mặc định | Bullish: đáy râu đến open nến ngược cuối; bearish: open nến ngược cuối đến đỉnh râu |

| Lifecycle | Ý nghĩa sử dụng |
| --- | --- |
| `CANDIDATE` | Ứng viên, chưa phải xác nhận |
| `CONFIRMED`, `ACTIVE` | Đã xác nhận, còn hiệu lực theo gate |
| `TOUCHED`, `PARTIALLY MITIGATED` | Đã tiếp xúc sau khi rời zone; giảm chất lượng, phải đọc độ sâu |
| `MITIGATED` | Độ sâu đạt ngưỡng, mặc định 50% chiều cao zone; không còn active theo hàm chọn OB |
| `INVALIDATED` | Giá vượt biên vô hiệu theo close hoặc wick đã cấu hình; mặc định kiểm tra close, có dung sai |
| `EXPIRED` | Tuổi đạt `OB_ExpiryBars`, mặc định 300 nến TF nguồn sau xác nhận |

Các nến nằm liên tiếp trong cùng lần tiếp xúc không được tăng touch count từng nến. Muốn có lần tiếp xúc mới, giá phải rời zone rồi quay lại. Nhãn được vẽ không chứng minh zone còn đủ điều kiện vào lệnh: `OB_ShowMitigated=true` mặc định vẫn cho xem zone đã mitigated.

### 6.4. Vì sao có phân tích OB nhưng chart không vẽ?

[Renderer unified](../Include/ICTUnifiedRenderer.mqh) còn lọc theo tier, `Chart_Zone_Timeframe`, score xác nhận tối thiểu, grade hiện tại khi bật strong-only, lifecycle và số zone tối đa. Mặc định `OB_MinStrengthToDraw=60`, `OB_MaxVisibleZones=12`, `EnableStrongOBOnly=false`.

`Chart_Zone_Timeframe=PERIOD_CURRENT` chọn **TF chart hiện tại** cho các zone chịu filter; không chọn đồng thời tất cả TF được phân tích. Nếu chart TF khác LTF/MTF/HTF do override, có thể không có zone cùng TF để vẽ. Chọn một TF đang được engine phân tích, rồi xem lại `Context_Show*` và quyền hiển thị zone.

<a id="liquidity"></a>

## 7. Liquidity, sweep và ML/DL: phân biệt sự kiện với dự báo

### 7.1. Pool nguồn, pool đích và sự kiện giá

BSL/SSL được suy luận từ swing, EQH/EQL và các cực trị kỳ trước. IRL/ERL mô tả vị trí pool so với dealing range; OB/FVG/BPR là các vùng giá riêng. Cùng mức giá chưa chắc là cùng pool: cần ID nguồn và TF để đối chiếu.

| Sự kiện | Điều kiện khái quát | Điều không được suy ra |
| --- | --- | --- |
| Test/touch | Giá quay lại mức hoặc vùng dung sai sau một lần rời đi | Đã xuyên mức và reclaim |
| `LIQUIDITY_SWEEP` | Xuyên mức đủ penetration, sau đó có close reclaim theo reducer | Giá chắc chắn đảo chiều hoặc đã có MSS |
| Breakout candidate | Có close ngoài mức nhưng chưa đủ quy tắc xác nhận | Đã breakout hoàn tất |
| `BREAKOUT_CONFIRMED` | Đạt số outside close hoặc nhánh displacement được cấu hình | Mức chắc chắn giữ sau retest |
| `FALSE_BREAKOUT` | Candidate/breakout bị reclaim theo quy tắc | Tự động có kế hoạch reversal hợp lệ |
| `RETEST_CONFIRMED` | Quay lại mức đã phá và giữ hướng trong cửa sổ hợp lệ | Một lệnh đã được khớp |

Mặc định breakout confirmation 2 nến, nhưng `Range_Breakout_Displacement_Confirms=true` có nhánh xác nhận bằng displacement; không mô tả mọi breakout đều phải chờ đúng 2 nến. Cửa sổ retest mặc định 8 nến LTF. Chi tiết nằm trong [Range Inputs](../Include/ICTRangeInputs.mqh) và [Range Engine](../Include/ICTRangeEngine.mqh).

**Giới hạn kiến trúc còn lại:** snapshot range vẫn có một dealing range HTF làm ngữ cảnh chính, với sự kiện được theo dõi trên LTF. Có pool/overlay nhiều TF chưa đồng nghĩa có ba state machine breakout hoàn toàn độc lập cho LTF/MTF/HTF.

### 7.2. Sweep lặp lại phải là các sự kiện độc lập

Reducer dùng cùng pool ID và side, yêu cầu khoảng tách và rời mức đủ rejection để rearm; không rearm rồi tạo sweep mới trên cùng nến. Mặc định `Sweep_Minimum_Bars_Between=2`, `Sweep_Validation_Window_Bars=3`, `Sweep_Rejection_Distance_Ticks=3`; các cờ hiển thị sweep #1/#2/#3+ nằm riêng. Lớp chart/dashboard có thêm `Sweep_Second_Maximum_Bars=90`: chỉ hiển thị sweep #2/#3+ khi các sweep trước cùng pool đã xác nhận và xác nhận hiện tại cách xác nhận #1 tối đa 90 nến LTF.

Một lần chạm thường sau sweep #1 chưa đủ thành sweep lặp lại. Nhãn sequence có thể là `CANDIDATE`, `CONFIRMED` hoặc `INVALIDATED`; sweep #N chỉ đủ điều kiện hiển thị khi các sweep trước cùng pool/side đã xác nhận. Horizon 90 nến là điều kiện hiển thị tham khảo; không đổi reducer, `SweepMode` hoặc gate giao dịch. Sweep #2/#3+ ngoài horizon vẫn thuộc lịch sử native nhưng không được vẽ trong lớp sequence có horizon này.

Reducer native vẫn không đặt khoảng cách tối đa giữa hai sweep. Lớp hiển thị áp dụng horizon riêng và ghi số nến LTF thực tế từ xác nhận #1; khoảng #1–#N được cộng từ các khoảng liền kề trong sequence, còn pool không có sequence boundary phải khớp sự kiện #1 cùng pool/side/TF/level và đo trên rates đóng. Thiếu endpoint, spacing, hay identity duy nhất thì không hiển thị sweep lặp lại. Không suy số nến từ elapsed time khi có nghỉ phiên. Renderer ưu tiên giữ sweep #1/#2 khi giới hạn số nhãn; chưa có xác suất second-sweep được huấn luyện.

Nguồn: [reducer sweep sequence](../Include/ICTSweepSequence.mqh), [range renderer](../Include/ICTRangeRenderer.mqh), [dashboard Smart](../Include/ICTSmartDashboard.mqh), [nghiên cứu second test/second sweep](DEEP_LEARNING_ADVISORY_20261120.md).

**Bổ sung ngày 02/12 — lịch sử swing-pool trên chart:** hai EA dùng [detector lịch sử](../Include/ICTSweepHistory.mqh) và [renderer lịch sử](../Include/ICTSweepHistoryRenderer.mqh) để quan sát sweep từ swing đã xác nhận, ngay cả khi chưa có dealing range hợp lệ. Mặc định lấy 360 nến seed, hiển thị trong 90 nến chart gần nhất; khoảng từ xác nhận #1 tới #N không vượt 90 nến của TF nguồn. Đây là cửa sổ riêng với `Sweep_Second_Maximum_Bars` của snapshot range. Khoảng nghỉ phiên không được quy đổi thành nến; MN1 dùng ngày đóng tháng lịch.

**Bổ sung ngày 04/12 — hiển thị native #2/#3+:** horizon range hiện áp dụng cho mọi sweep #N từ #2 trở lên, tính tổng số nến đóng từ xác nhận #1 thay vì chỉ lấy khoảng liền trước. Native sweep không có sequence boundary dùng #1 cùng pool, side, TF sự kiện và level; khoảng nến được đo trên rates đã đóng, bỏ qua khoảng nghỉ phiên. Tooltip/focus ghi `#N` và số nến từ #1; lịch sử chart/HTF đếm riêng #2 và #3+. Các kiểm tra mới có trong [fixture spacing](../Tests/ICTSweepHistoryFixtures.mqh) và [test sweep focus](../Tests/ICTSweepFocusTests.mq5), nhưng chưa chạy lại runner sau lần bổ sung.

Mỗi TF chart có ngân sách 6 nhãn, mỗi TF cao hơn có 3 nhãn riêng. Ưu tiên sweep lặp lại rồi độ mới; giữ số thứ tự trong seed kể cả khi #1 đã ra ngoài cửa sổ hiển thị. Cờ #1/#2/#3+ và `EnableMultiSweepAnalysis` vẫn được áp dụng. HTF chỉ cung cấp ngữ cảnh khi reclaim đã đóng không muộn hơn sự kiện đang xét. Đường nối dùng wick trước của cùng pool và chỉ vẽ khi điểm đầu còn trong cửa sổ chart. Do seed hữu hạn, số thứ tự/ID của pool ngoài seed không được bảo đảm khi tải lại; lớp này không phải journal lưu bền.

Tooltip/Dashboard ghi riêng dự báo DNN hướng close khi TF và thời điểm train/calibration phù hợp; không coi đó là xác suất sweep #2/#3. Lớp quan sát không sửa snapshot quyết định, điểm, gate hoặc quyền thực thi. Cache làm mới theo nến đóng, retry dữ liệu thiếu sau 5 giây; chưa benchmark tải hay nghiệm thu hiển thị MT5. Muốn tắt riêng lớp bổ sung, đặt `Sweep_History_Enable=false`.

[Preset XAUUSD H1](ICT_XAUUSD_H1_REFERENCE_20261127.set) được bổ sung các mặc định sweep ngày 30/11–02/12, hiện có **303 Inputs** (296 ở mốc gốc 27/11). Chưa nạp preset vào terminal; các mô tả 296 Inputs trong lịch sử bên dưới thuộc lần đối chiếu 27/11.

### 7.3. Ma trận PD Array và giới hạn DL hiện tại

Dashboard có ma trận tối đa 12 vùng, ghép snapshot range với các vùng MTF theo cùng symbol và thời điểm `asof`. Mỗi hàng ghi nguồn/TF, loại array, hướng, vị trí midpoint so với dealing range, lifecycle và `PD fit`. Nguồn gồm FVG/OB/Breaker của range; ở Smart engine bổ sung FVG/BPR của từng tier và Strong OB còn hoạt động. Header ghi Low/EQ/High, giá đóng và vùng Premium/Discount hiện tại. Snapshot thiếu hoặc lệch thời điểm được hiển thị là chưa có dữ liệu, không giữ lại giá cũ.

`PD fit` là quy tắc ngữ cảnh mô tả: bullish array trong Discount và bearish array trong Premium được ghi `ALIGNED`; trường hợp ngược chiều là `COUNTER`; quanh EQ hoặc ngoài dealing range giữ nhãn riêng. Đây không phải gate giao dịch, dự báo phản ứng hay bằng chứng một vùng sẽ giữ giá.

Ma trận hiển thị DNN hiện có ở cùng ngữ cảnh nhưng không trộn đầu ra thành xác suất của array: ba lớp chỉ là hướng close tăng/giảm/ngang sau H nến của model OHLC hiện hành, kèm trạng thái đạt gate kiểm định hoặc tham khảo. Model `32-12-6-3` chưa được học feature Premium/Discount/FVG/OB/BPR native, chưa dự báo phản ứng một array và chưa dự báo sweep #2. Vì vậy không gán tỷ lệ DNN cho từng hàng PD hoặc sweep. Phương án nhãn, feature và kiểm định riêng nằm trong [nghiên cứu PD/DL](DEEP_LEARNING_ADVISORY_20261120.md).

Nguồn hiển thị: [ma trận dashboard](../Include/ICTAnalyticalDashboard.mqh), [range zones](../Include/ICTRangeTypes.mqh), [MTF tiers](../Include/ICTUnifiedAnalysis.mqh), [DNN local](../Include/ICTStatisticalLearning.mqh).

### 7.4. MSS và ưu tiên H1 trên chart

Sweep focus dùng swing đã xác nhận trước wick, chờ nến đóng sau reclaim phá swing và displacement theo cấu hình. Nếu thiếu xu hướng trước đó phù hợp, nhãn có thể là “đã phá swing”, không gọi MSS. Hết cửa sổ chờ hoặc đóng vượt cực trị sweep tạo trạng thái hết hạn/thất bại tương ứng.

`Sweep_Focus_Prefer_H1=true` ưu tiên sự kiện thuận cấu trúc H1 **tại thời điểm reclaim**, rồi xét độ mới và TF nguồn. SSL ↑ thuận H1 tăng; BSL ↓ thuận H1 giảm. H1 tham chiếu dùng 120 nến đã đóng, không lấy H1 đóng về sau để xếp hạng sự kiện cũ. Đây là ưu tiên hiển thị, không phải veto giao dịch mới.

Mức BSL/SSL untouched hiện dùng nét đứt 1 px, BSL cam hổ phách, SSL xanh lam, điều chỉnh tương phản theo nền. Mô tả “đường liền 3 px” của bản 1.07 đã được thay ở bản 1.08. Xem [hướng dẫn sweep/MSS](LIQUIDITY_SWEEP_MSS_20261120.md) và [renderer focus](../Include/ICTSweepFocusRenderer.mqh).

### 7.5. Bốn bài toán khác nhau

| Bài toán | Output / horizon hiện có | Trạng thái |
| --- | --- | --- |
| Hướng close tương lai | Logistic và DNN local `32 → 12 → 6 → 3`; mặc định H=4 nến | Có mã; 32 là số feature đầu vào, không đồng nghĩa TCN học chuỗi 32 nến |
| Phân tích sớm đa nhóm | Điểm BUY/SELL từ giá, nến, liquidity, zone, SMT và DNN | Có mã; mặc định ngưỡng 55, hai nhóm định hướng, một nhóm ủng hộ; yêu cầu DL |
| First-touch untouched | BSL trước / SSL trước / chưa chạm; mặc định H=12 nến LTF | Model riêng; cần pool native đúng, coverage và điều kiện kiểm định |
| Second test / second sweep hoặc TP trước SL | Target sau sweep #1 hoặc theo kế hoạch entry/SL/TP đã đóng băng | Chưa có model broker đã nghiệm thu cho các target này |

Phân tích sớm mặc định `Analysis_Strict_MTF=false`, có thể xuất hiện khi MTF chưa đồng thuận. `Analysis_Allow_Experimental_DL=true` cho phép DNN hiệu chỉnh nhưng chưa vượt prior hoặc có cảnh báo miền feature được trình bày với nhãn và giảm trọng số phù hợp; có thể tắt lựa chọn này. Thiếu DL khi `Analysis_Require_Deep_Learning=true` không được thay bằng heuristics rồi gọi là dự báo DNN.

Cách tính điểm sớm trong [hàm đánh giá hiện tại](../Include/ICTAnalyticalConsensus.mqh): mỗi nhóm có giá trị có dấu `v_i` trong [-1,1]; nhóm gần trung tính có độ lớn <0,025 không tham gia trung bình. Nhóm kỹ thuật có trọng số 1; DNN đạt gate kiểm định có trọng số 1, DNN experimental là 0,35. Hướng `d` lấy từ DNN khi được sử dụng; DNN ưu tiên đi ngang hoặc chênh lệch BUY–SELL <0,04 chưa cho tín hiệu.

```text
mean = sum(w_i × v_i) / sum(w_i)
score = 50 × (1 + d × mean) + d × (3 × bias_HTF + 2 × bias_MTF)
Nếu experimental: score = 50 + 0,65 × (score - 50)
Cuối cùng giới hạn score trong [0,100].
```

`d` và bias tăng/giảm dùng +1/-1, bias trung tính là 0. Nhóm được tính là ủng hộ khi `d × v_i >= 0,1`; vẫn phải đủ số nhóm, số ủng hộ và ngưỡng điểm đã cấu hình. Vì công thức có trọng số và điều chỉnh bối cảnh, **điểm 70 không có nghĩa 70% lệnh thắng**.

First-touch có gate riêng chặt hơn: model khớp pool replay/native, train/calibration/test đủ, hiệu chỉnh hợp lệ, vượt prior và đối chứng khoảng cách, feature trong miền được kiểm tra, pool chưa bị chạm sau snapshot. Các OHLC chạm hai mức trong cùng nến mà không xác định được thứ tự và gap chưa phân loại bị loại; tỷ lệ công bố vì vậy có điều kiện trên mẫu xác định được nhãn, không phải xác suất tick vô điều kiện.

Replay chẩn đoán ngày 23/11 trên 10 symbol, mỗi symbol giữ 64 nến cuối: tổng 640 nến được đánh giá **cho mỗi TF** M5/M15/H1, tìm 130/113/109 ứng viên; tổng **352**, gồm **268 tham khảo experimental**. Đây là kết quả thuật toán trên dữ liệu MT5 xuất ra, không phải 352 lệnh, win rate hoặc ảnh chart native. [CSV kết quả](../Tests/Reports/ICT_ANALYTICAL_MARKET_20261123.csv), [JSON phạm vi và tổng](../Tests/Reports/ICT_ANALYTICAL_MARKET_20261123.json), [chẩn đoán DL](DL_SIGNAL_DIAGNOSIS_20261123.md).

### 7.6. Hướng nghiên cứu có thể kiểm chứng

Ưu tiên dữ liệu và hợp đồng sự kiện trước khi tăng độ phức tạp model. TCN causal W=32 + context MTF/SMT/OB là **ứng viên đề xuất**; chưa có TCN/Transformer broker được huấn luyện và chứng minh tốt hơn trong EA. Công trình gốc về TCN cung cấp cơ sở thử một kiến trúc chuỗi, không chứng minh lợi thế trên dữ liệu tài chính của dự án. [Bai, Kolter và Koltun, 2018](https://arxiv.org/abs/1803.01271).

Theo [nghiên cứu dữ liệu US500 đã ghi nhận](DEEP_LEARNING_ADVISORY_20261120.md), CSV có 47.066 nến, 520 khoảng >15 phút, chuỗi liên tục dài nhất 92; cửa sổ 128/256 không có mẫu liên tục. Đây là thống kê của nguồn đó, chưa đo lại trong lần rà soát này. [Sequence Python](../ai/market/research/sequences.py) loại timestamp không liên tục; local có cách đếm nến giao dịch khác. Cần thống nhất gap do đóng phiên và gap thiếu dữ liệu trước khi so model trên cùng tập mẫu.

Với second-sweep, đóng băng pool/giá và mốc xác nhận sweep #1; theo dõi trong H nến các kết quả cạnh tranh: sweep #2, breakout/consume trước #2, hoặc hết hạn. Gap và thiếu coverage phải có trạng thái chưa xác định/censoring riêng. Các episode cùng pool/range cần được nhóm khi chia train/test, tránh coi mọi nến là mẫu độc lập.

Nghiệm thu model cần walk-forward, calibration riêng, purge theo thời gian nhãn chồng lấn, holdout cuối chưa dùng chọn model, baseline cùng cohort và đầy đủ chi phí. Dùng Brier/log loss để đánh giá xác suất; đánh giá kinh tế còn cần kết quả sau spread, commission và slippage. Không đổi cờ xác minh dữ liệu chỉ để có output phần trăm.

MT5 hỗ trợ chạy ONNX qua bước load model, đặt shape và suy luận; việc nền tảng hỗ trợ không chứng minh repo đã có adapter TCN. Khi triển khai cần đối chiếu cùng input/output giữa Python–ONNX–MQL, đo độ trễ và chạy shadow trước. [MQL5 — Running an ONNX model](https://www.mql5.com/en/docs/onnx/onnx_mql5).

<a id="quyet-dinh"></a>

## 8. Quyết định native, lịch sử và rủi ro

### 8.1. Các cổng để xác nhận BUY/SELL trong nhánh Smart

| Cổng | Điều kiện chính | Trạng thái/lý do khi chưa đạt |
| --- | --- | --- |
| 1. Dữ liệu | Snapshot hợp lệ, đủ ba tầng, thời điểm khớp | `DATA INSUFFICIENT` / lỗi snapshot |
| 2. HTF | Bias cùng hướng ứng viên | `NO_TRADE` |
| 3. MTF | Structure/setup cùng hướng, zone hợp lệ, chronology đúng | `NO_TRADE` |
| 4. LTF | Trigger trên nến đóng, reaction hợp lệ sau setup/structure | `WATCH_BUY` / `WATCH_SELL` |
| 5. SMT khi bắt buộc | Có cùng hướng, không có xung đột/ngược hướng hợp lệ | `NO_TRADE: required SMT...` |
| 6. Mục tiêu | Có TP1 đúng phía và target pool ID | `TARGET UNAVAILABLE` |
| 7. Kế hoạch/risk | Hình học Entry–SL–TP, RR ròng tối thiểu 2 và các gate tài khoản/broker | `RISK FILTER FAIL` |
| 8. Lưu/publish | Journal và bản ghi quan sát hợp lệ; live plan nhất quán với tín hiệu đã chốt | Không cấp xác nhận nếu không lưu hoặc không đối chiếu được |

Nguồn: [ICTEvaluateSignal](../Include/ICTSignalResult.mqh), [ICTBuildUnifiedSignal và adapter](../Include/ICTUnifiedDecisionAdapter.mqh), [journal](../Include/ICTSignalHistory.mqh).

**Không yêu cầu mọi bằng chứng xuất hiện cùng một nến.** Ở range mode, displacement và structure có thể được xác nhận trước; nến reaction mới không cần lặp thêm BOS và displacement lần nữa. Nhánh legacy có điều kiện reaction riêng. Điểm confluence vẫn được dùng trong engine nhưng không được vượt gate thiếu tầng, trigger, target hoặc risk.

TP2 thiếu thì hiển thị N/A; không tạo mục tiêu giả chỉ để đạt RR. Hình học gross RR đẹp chưa đủ nếu chi phí khiến net RR dưới ngưỡng. Một zone OB mạnh chỉ cung cấp bằng chứng setup, không tự tạo xác nhận vào lệnh.

### 8.2. Ba ví dụ thực hành

| Tình huống | Diễn giải đúng |
| --- | --- |
| M5/H1/D1: D1 tăng, H1 setup tăng, SSL sweep, reaction M5 đã đóng, có TP1 và mọi gate risk đạt | Có thể `BUY_CONFIRMED`; nếu SMT bắt buộc còn phải có bằng chứng SMT đủ điều kiện |
| D1 giảm, H1 setup giảm, BSL sweep nhưng M5 chưa có reaction hợp lệ | `WATCH_SELL`; mũi tên BSL sweep không thay trigger SELL |
| OB 95 điểm, DNN thiên mua, nhưng HTF trung tính hoặc thiếu target | Phân tích sớm có thể vẫn hiện tham khảo; native chưa được BUY xác nhận |

Ví dụ chỉ minh họa thứ tự điều kiện của mã, không phải dự báo giá hoặc khuyến nghị giao dịch một symbol cụ thể.

### 8.3. WATCH, bản ghi bất biến và thời điểm quan sát

- Bản ghi **chưa xác nhận** có thể được cập nhật trong cùng nến khi dữ liệu hoặc gate risk phục hồi; có thể chuyển WATCH → CONFIRMED nếu đủ điều kiện.
- Sau khi xác nhận, journal không đổi hướng, giá Entry/SL/TP hoặc biến một tín hiệu cũ thành tín hiệu khác. Nếu live recheck thất bại hoặc kế hoạch khác bản ghi đã chốt, trạng thái hiện hành phải phản ánh veto; mũi tên lịch sử vẫn giữ.
- `asof`/confirmation time biểu diễn mốc bằng chứng của nến. Nếu xác nhận được quan sát muộn hơn do dữ liệu/risk phục hồi, reason có thêm thời điểm `observed ... broker time`. Không dùng mốc nến để giả định tín hiệu đã sẵn sàng từ đúng thời điểm đóng.
- Journal theo account/chart/symbol/timeframe; chart mới không có journal sẽ tích lũy tín hiệu mới, không tự backfill 60 nến bằng trạng thái tài khoản hôm nay.
- Retention có thể dọn tín hiệu ra ngoài cửa sổ. “Bất biến” áp cho bản ghi xác nhận trong hợp đồng lịch sử; không có nghĩa mọi object luôn tồn tại hoặc mọi byte file chỉ được append.

Các mô tả cũ “WATCH không bao giờ được nâng lên trong cùng nến” đã được thay bởi [logic same-bar và reconcile](../Include/ICTSignalResult.mqh). Replay DL dùng model hiện có cũng không tương đương journal dự báo live bất biến.

### 8.4. Rủi ro: target, trần và hai ngân sách ngày

| Thông số | Mặc định/giới hạn | Ý nghĩa |
| --- | --- | --- |
| Risk mục tiêu | 0,25%/lệnh | Mục tiêu tính lot khởi đầu |
| Risk tối đa mỗi lệnh | 3% | Trần, không phải mức bắt buộc sử dụng |
| Lỗ ngày / ngân sách risk ngày | 6% | Hai phép kiểm tra riêng, cùng giới hạn cấu hình |
| Tổng risk đồng thời | 3% | Mặc định của gate; tính vị thế + pending + lệnh mới |
| Net RR tối thiểu | 2 | Sau chi phí cấu hình/ước lượng |
| Margin Auto Trader | 20% Equity | Kết quả dự kiến qua `OrderCheck`, trước khi gửi |

Vốn tính lot là **`min(reference bảo vệ, Balance, Equity)`**. Phần trăm mặc định trên bảng rủi ro dùng **`min(Balance, Equity)`**; hai mẫu số có thể khác. Gate xét cả rủi ro mất vốn từ entry và phần Equity có thể trả lại từ mức lời hiện tại tới SL, không dùng lời khóa của vé này bù risk vé khác.

**Chốt lỗ ngày** xét P/L ngày theo cách tính hiện hữu và kịch bản tới SL, pending, lệnh mới. **Chốt risk cộng dồn** (`Daily_Risk_Budget_Enable=true`) cộng rủi ro SL ban đầu của deal mở hôm nay, gồm lệnh đã đóng; thắng không hoàn lại ngân sách. Thiếu history SL gốc thì chặn, không thay bằng SL trailing hiện tại.

Ví dụ vốn tính risk 10.000: target 0,25% tương ứng 25 trước các bước tính lot/chi phí; trần lệnh 300, trần ngày 600. Nếu đã dùng 550 risk gốc trong ngày, đề xuất mới risk 100 vượt ngân sách cộng dồn dù các lệnh trước có lời. Ví dụ ngân sách ngày giả định các gate khác đều đạt; trần tổng đồng thời vẫn được kiểm tra riêng.

**Phần còn thiếu:** chưa có snapshot/latch Equity đầu ngày bền vững, có xử lý nạp/rút và khóa hết ngày sau lần chạm ngưỡng. `day_net` hiện không phải drawdown từ Equity lúc 00:00; vị thế qua đêm, phí hạch toán khác loại deal và gap/slippage cần đối chiếu riêng.

Các mức 3%/6% giới hạn việc cấp thêm risk theo phép tính hiện hữu. Khi gap, trượt giá hoặc thiếu thanh khoản, lỗ thực thi có thể vượt số tiền ước tính tới SL.

Controller khẩn cấp mặc định 3% lỗ thả nổi **một vị thế** vẫn là cơ chế khác, có thể đóng toàn tài khoản khi đã bật/đúng xác nhận; không đổi tên nó thành controller lỗ ngày 6%. Gate mở mới chỉ kiểm soát các đường đã tích hợp, không chặn người dùng hoặc EA khác gửi trực tiếp.

Chi tiết: [Risk Policy](RISK_POLICY.md), [preset thận trọng](ICT_LIVE_CONSERVATIVE.set), [Position Risk](../Include/ICTPositionRisk.mqh). `OrderCheck()` thành công cũng không bảo đảm lệnh sẽ thực thi thành công; cần đọc kết quả server và kiểm tra lại trạng thái khi gửi. [MQL5 — OrderCheck](https://www.mql5.com/en/docs/trading/ordercheck).

<a id="cau-hinh"></a>

## 9. Cấu hình thực dụng và cách đọc dashboard

### 9.1. Bộ Inputs quan trọng để bắt đầu trên Smart

Đây là giá trị trong nguồn hiện tại, không phải một preset đã được tối ưu cho broker. Các Inputs shared có thể tồn tại ở DecisionSupport/indicator nhưng không mặc nhiên đi qua cùng nhánh quyết định như Smart.

| Nhóm | Inputs / mặc định | Cần kiểm tra khi thay |
| --- | --- | --- |
| MTF | `AutoTimeframeMapping=true`, `MTF_Mode=ICT_MTF_AUTO`, ba override mới `PERIOD_CURRENT` | Thứ tự tier, chart TF khác LTF, Inputs MANUAL cũ |
| SMT | `SMTMode=SMT_SELECTION_AUTO`, `SMT_Timeframe_Mode=AUTO_ALL` | Tên broker chính xác, slot còn bật, relation và lịch sử đủ |
| Gate SMT | `SMTRequiredForConfirmation=false`, `Mandatory_SMT=false` | OFF + bắt buộc làm Smart từ chối khởi tạo vì cả hai slot đều tắt |
| OB | `EnableAutoOB=true`, `OB_UseMultiTimeframe=true`, `OB_AutoTimeframeMapping=true` | Hai cờ cuối cùng bật mới phân tích OB nhiều tier |
| Vẽ OB | `EnableStrongOBOnly=false`, `OB_MinStrengthToDraw=60`, `OB_MaxVisibleZones=12` | Grade/lifecycle hiện tại, filter TF và zone trùng được hạn chế |
| Zone | `Chart_Zone_Timeframe=PERIOD_CURRENT`, `Context_ShowLTF/MTF/HTF=true` | CURRENT là TF chart, không phải chế độ hiện tất cả zone |
| Tín hiệu | `SignalHistoryClosedBars=60`, `ShowConfirmedSignals=true` | Journal hiện có và retention theo LTF |
| Sweep range #2/#3+ | `Sweep_Second_Maximum_Bars=90` | Khoảng từ xác nhận #1 cùng pool tính bằng nến LTF đã đóng; thiếu spacing/identity hoặc vượt 90 thì không hiển thị sweep lặp lại |
| Lịch sử sweep chart | `Sweep_History_Enable=true`, `Sweep_History_Bars=90`, `Sweep_History_Seed_Bars=360` | Cần đủ seed; khoảng #1–#N tính bằng nến TF nguồn; không thay journal native |
| Lịch sử sweep HTF | `Sweep_History_Show_HTF=true`, `Sweep_History_Chart_Maximum=6`, `Sweep_History_HTF_Maximum=3` | HTF bị cắt theo cửa sổ chart, có ngân sách riêng; dùng các cờ `ShowSweep1/2/3Plus` hiện có |
| Phân tích sớm | `Analysis_Enable=true`, `Analysis_Minimum_Score=55`, `Analysis_Minimum_Groups=2`, `Analysis_Minimum_Supporters=1` | Điểm bằng chứng, không phải xác suất; nhóm trung tính không thay nhóm định hướng |
| Điều kiện DL | `Analysis_Require_Deep_Learning=true`, `Analysis_Strict_MTF=false`, `Analysis_Allow_Experimental_DL=true` | Nhãn tham khảo, calibration, baseline, margin hướng và feature |
| ML local / first-touch | `ML_Statistics_Enable=true`, horizon 4; `ML_Liquidity_Enable=true`, horizon 12 | Hai model/nhãn riêng; thời gian fit và coverage |
| Risk | `Risk_Per_Trade=0.25`, `Maximum_Risk_Per_Trade=3`, `Daily_Loss_Limit_Percent=6`, `Portfolio_Risk_Limit_Percent=3` | Vốn, history SL gốc, pending, phí và bảo vệ |
| Quyền | `Auto_SLTP_Enable=false`; Auto Trader `Enable_Auto_Entry=false` | Bật/sửa quyền là thao tác riêng với việc hiển thị phân tích |

Nguồn cấu hình: [Unified Inputs](../Include/ICTUnifiedInputs.mqh), [Analytical Dashboard](../Include/ICTAnalyticalDashboard.mqh), [Statistical Dashboard](../Include/ICTStatisticalDashboard.mqh), [EA Inputs](../Experts/ICTDecisionSupportEA.mq5), [Auto SL/TP](../Include/SmartAutoPositionSLTP.mqh).

### 9.2. Ba tình huống cấu hình thường gặp

| Mục đích | Cấu hình | Kết quả cần mong đợi |
| --- | --- | --- |
| Quan sát M5 theo mặc định | Giữ mapper AUTO; SMT AUTO_ALL; chưa bật quyền thực thi | Dashboard M5/H1/D1; có thể chờ vì thiếu peer, structure hoặc DNN |
| Broker không có DXY hoặc tên peer AUTO | Nhập tên chính xác vào `SMTSymbol1/2`; tắt slot không dùng bằng `SMT_SLOT_DISABLED`; giữ `SMT_SELECTION_AUTO` để kết hợp peer nhập tay và slot tắt | Peer hợp lệ hoạt động riêng; peer tắt/thiếu có lý do rõ |
| Muốn SMT cố định H1 | `SMT_Timeframe_Mode=SMT_MANUAL`, `SMT_ManualTimeframe=PERIOD_H1` | SMT chỉ H1; mapper MTF khác vẫn giữ cấu hình của nó |

Nếu chọn `SMTMode=SMT_SELECTION_MANUAL`, hàm cấu hình chuyển cả hai slot sang MANUAL; đừng giả định mode DISABLED của slot vẫn có ưu tiên cao hơn lựa chọn tổng này. Slot có tên rỗng không tạo dữ liệu thay thế.

### 9.3. Bố cục và màu

- **Bảng phân tích:** bối cảnh đa khung lên đầu; các nhóm quyết định, SMT, liquidity/breakout, Strong OB và kế hoạch/risk. Có thu gọn nhóm, đổi trang khi cần, ẩn/hiện và kéo vị trí.
- **Bảng rủi ro:** một trang, **5 mục chính**, mặc định bên phải, 420 × tối đa 420 px; chi tiết và RR từng vé nằm trong tooltip. Nguồn hiện tại dùng metric 0/1/2/4/10, không hiển thị đủ 12 dòng cũ.
- **Vị trí mặc định của hai EA:** `Dashboard_Y=60`, `Position_Risk_Y=60`. Giá trị 80 trên chart/preset cũ vẫn tồn tại tới khi sửa/nạp Inputs.
- **Màu luôn đi kèm chữ:** đỏ cho lỗi/âm/thiếu dữ liệu, vàng cho cảnh báo, xanh cho lời hoặc bảo vệ đang giám sát. N/A/CHƯA ĐỦ không được đổi thành 0 risk hoặc 0% xác suất.
- **Cửa sổ nhỏ:** bảng có thể giảm font, chỉ giữ các mục đầu và ghi số mục đang hiện. Hãy mở đủ diện tích trước khi kết luận thiếu dòng.

Số dòng hiển thị do [ICTPositionSummaryCount và ICTPositionSummaryMetric](../Include/ICTPositionRiskRenderer.mqh) quyết định. Việc tài liệu cũ còn ghi 12 dòng không phải yêu cầu bật thêm trang rủi ro.

<a id="cau-hinh-anh-xauusd-h1"></a>

### 9.4. So sánh hai chart XAUUSD H1 và cấu hình theo ảnh mẫu — 27/11/2026

#### 9.4.1. Phạm vi đối chiếu và kết luận chính

Ảnh người dùng cung cấp cho thấy **XAUUSD H1**, tên EA `ICTSmartDecisionEngineEA`, ba tầng **H1/H4/D1**, vùng hiển thị **H1**, đường MA đỏ, nền trắng và bảng trái đang ở `Trang 1 / 29`. Hai đường dẫn ảnh trong lượt trao đổi là cùng một khung cảnh ở hai độ phân giải; không dùng chúng như bằng chứng của hai chart khác nhau.

Đối chiếu hai chart dựa trên profile **Default** của terminal tương ứng: `chart04.chr` lưu lúc **09:20:38** và `chart15.chr` lưu lúc **09:20:39 ngày 27/11/2026**, theo giờ máy. Có thể tìm chúng bằng **File → Open Data Folder → MQL5 → Profiles → Charts → Default**. Đây là dữ liệu cấu hình đã lưu sau thời điểm ảnh, không phải quan sát trực tiếp chart thứ hai đang chạy. Computer Use báo `native pipe unavailable`, nên chưa xác nhận hình ảnh hiện hành của chart thứ hai.

**Khác biệt chính trong bản lưu:** chart A có Smart EA, chart B chưa có EA. Màu nến và SMA đã giống nhau. Vì vậy, muốn chart B có các lớp ICT như ảnh, cần gắn đúng EA và nạp Inputs; chỉ đổi màu hoặc thêm indicator MA sẽ chưa đủ.

| Thành phần | Chart A — cấu hình phù hợp ảnh mẫu, `chart04.chr` | Chart B — XAUUSD H1 còn lại, `chart15.chr` | Đề nghị đồng bộ |
| --- | --- | --- | --- |
| Symbol / khung | XAUUSD / H1 | XAUUSD / H1 | Giữ cùng symbol broker và H1 |
| EA | Có `ICTSmartDecisionEngineEA`, đường dẫn nhánh `ict_engine_EA` | Không có khối expert trong file đã lưu | Gắn Smart EA vào B, rồi nạp preset bên dưới |
| MTF | AUTO, override mới đều CURRENT → H1/H4/D1 | Không có Inputs EA để chạy bộ MTF này | Giữ AUTO; không chép H4/M15/M5 legacy làm ba tầng thực |
| Nến và nền | Nền trắng, nến tăng RGB 38/166/154, giảm RGB 239/83/80 | Cùng các giá trị này | Không cần đổi màu để khắc phục thiếu lớp ICT |
| Grid / volume / foreground | Tắt / tắt / tắt | Cùng cấu hình | Giữ giống nhau |
| Đường MA đỏ | Moving Average, period 14, method 0 = SMA, apply 1 = Close; nét liền 1 px | Cùng SMA 14 Close và màu/nét | Giữ một MA có sẵn; không gắn thêm bản trùng |
| Auto Scroll | Bật, `scroll=1` | Tắt, `scroll=0` | Bật ở B để theo nến mới như A |
| Chart Shift | Bật, khoảng trống phải 15,151515% | Bật, 18,181818% | Đưa về khoảng 15,15%; đây là bố cục, không đổi detector |
| Zoom / scale fix | `scale=16` trong profile, scale fix tắt | Cùng giá trị lưu | Khớp zoom bằng giao diện; không coi số scale nội bộ là Input EA |
| Các object đã lưu | Có namespace object ICT của EA | Không có namespace ICT đó; còn các object khác và dấu giao dịch lịch sử | Để EA dựng lại lớp phân tích; dấu giao dịch cũ không chứng minh B đang chạy EA |

File EX5 tại đúng đường dẫn expert của A và bản workspace đã đối chiếu SHA256, cùng là `F4A6EEA942EC4162AA55F31BB6DB9D72F0F7F109458E6BA888E40C199DB8A3D6`. Kết quả này xác nhận hai file trên đĩa giống nhau lúc kiểm tra; không tự chứng minh binary trong bộ nhớ terminal đã được nạp lại.

Fingerprint hai nguồn cấu hình: A `6E451DDD7244A715823887FE2C481EF8F5BF1DA86CFE0675A5B25F93BE4CA418`; B `79336DD923DFC9C55C275C093A244E109D955DF4B9F61562D4840E58C61559D1`. Đọc profile không làm thay đổi chart hoặc ghi lại file gốc.

#### 9.4.2. Bộ Inputs đề nghị: khớp cấu hình đã lưu của chart A

Dùng [preset XAUUSD H1 theo ảnh mẫu](ICT_XAUUSD_H1_REFERENCE_20261127.set), dành cho **Smart EA 1.11 trên chart H1**. File chứa **296 Inputs** lấy từ chart A, không chứa account credentials, ChartID hay object lịch sử. Preset không tự đổi khung chart, màu F8, MA, zoom, Auto Scroll hoặc trạng thái nút mắt.

| Nhóm | Giá trị trong preset | Ý nghĩa khi tái tạo ảnh |
| --- | --- | --- |
| Mapper | `AutoTimeframeMapping=true`, `MTF_Mode=0`, `LTFOverride=0`, `MTFOverride=0`, `HTFOverride=0` | Trên chart H1 tự ra H1/H4/D1; số 0 của override là CURRENT |
| Chọn vùng | `Chart_Zone_Timeframe=0`; `Context_ShowLTF/MTF/HTF=true` | Zone theo H1 chart, vẫn giữ bối cảnh ba tầng |
| Panel trái | Corner 0, X=12, Y=60, Width=320, Height=420, Font=11 | Giữ bố cục hẹp tương tự ảnh; số trang phụ thuộc nội dung/DPI, không cố định 29 |
| SMT | `SMTMode=0`, `SMT_Timeframe_Mode=3`, cả hai slot AUTO, relation AUTO, tên nhập tay rỗng | Giữ AUTO_ALL như bản lưu; nhãn H1/XAGUSD trong ảnh không có nghĩa SMT bị ghim riêng H1 hoặc peer DXY đã bị tắt |
| Cửa sổ | Context 60, SMT detection/display 60, signal history 60 | Giữ các phạm vi riêng đã giải thích tại phần 4.4 |
| Các lớp giá | `Show_FVG`, `Show_Order_Blocks`, `Show_SMT`, `Show_Premium_Discount`, `Show_Liquidity`, `Show_Structure` đều true | Cho phép vẽ các lớp khi có dữ liệu và điều kiện hợp lệ |
| BPR / Breaker | `EnableBPRDetection=true`, `ShowBPRZones=true`, `Show_Breaker_Blocks=true`, `Show_Rejection_Blocks=true` | Vùng `H1 BULL BPR` và `BB BUY: FAILED BEARISH OB` là hai loại riêng; Breaker không phải Strong OB mua thông thường |
| Strong OB | `EnableAutoOB=true`; strong-only=false; min draw=60; max zones=12; lookback=300; HYBRID | Giữ điều kiện và giới hạn nguồn, không tăng điểm chỉ để xuất hiện thêm vùng |
| Sweep focus | Enable=true, maximum=3, history=360, font=10, arrow=1, prefer H1=true, compact duplicates=true | Nhãn sweep nổi bật và MSS tham khảo như ảnh, tùy sự kiện thực |
| ML/DL | Local statistics=true; timeframe CURRENT; horizon 4; first-touch=true, horizon 12 | Hiện dự báo hoặc lý do đang chờ; không bảo đảm có phần trăm first-touch |
| Phân tích sớm | Enable/show=true; score 55; groups 2; supporters 1; require DL=true; strict MTF=false; DL margin 0,04 | Giữ đúng các gate của cấu hình mẫu |
| Bảng rủi ro | `Show_Position_Risk=true`, toàn tài khoản, capital mode 2, corner **3**, X/Y=12/60, 420×420; dùng chung renderer qua `ICTDecisionSupportEA.mq5`, vì `ICTSmartDecisionEngineEA.mq5` kế thừa EA này | Cả hai EA hiển thị cùng bảng; Corner 3 là phải trên; thu gọn bằng nút mắt |
| Đường SSL/BSL chưa chạm | `Range_Untouched_Level_Width=3` (có thể chỉnh 1–5), màu riêng BSL/SSL; renderer dùng chung cho cả hai EA | Chỉ đổi độ đậm nét vẽ; giữ nguyên phát hiện, trạng thái và điều kiện tín hiệu |
| Risk / quyền | Target 0,25%, trần lệnh 3%, ngày 6%, portfolio 3%; `Auto_SLTP_Enable=false`, `Range_Auto_Trading=false` | Preset sao lại cả Inputs risk; đây không chỉ là file màu sắc và không phải cấu hình tối ưu đã kiểm định |

Tên symbol AUTO vẫn cần tồn tại ở broker và qua gate dữ liệu/tương quan. Nếu thiếu XAGUSD/DXY, xử lý từng peer theo phần 5; không đổi sang relation cố định hoặc SMT bắt buộc chỉ để bắt chước nhãn trong ảnh.

Nguồn cơ chế: [Inputs unified](../Include/ICTUnifiedInputs.mqh), [renderer BPR/Breaker/SMT/OB](../Include/ICTUnifiedRenderer.mqh), [panel phân trang](../Include/ICTDashboardPanel.mqh), [risk panel và nút mắt](../Include/ICTPositionRiskRenderer.mqh). Preset đã chuẩn bị để người dùng xem/nạp; chưa áp dụng vào terminal.

Kiểm tra tĩnh đã đối chiếu toàn bộ cây include của Smart EA: **296/296 tên Input**, kiểu giá trị và giá trị gốc của A đều khớp; không thiếu hoặc trùng Input. Kết quả này không thay thế kiểm tra Load/reinit trong MT5.

#### 9.4.3. Thiết lập chart và MA ngoài preset

Trong **Properties của chart**, đặt Candlesticks, nền **White**, text **Black**, Bar up/Bull candle **RGB 38/166/154**, Bar down/Bear candle **RGB 239/83/80**. Tắt Grid, Volumes, Period separators và Chart in foreground. Bật Auto Scroll và Chart Shift; chỉnh khoảng trống bên phải khoảng **15,15%**, scale fix tắt. Các tùy chọn màu, foreground và shift thuộc chart, không phải Inputs EA. [MetaTrader 5 — Chart Settings](https://www.metatrader5.com/en/terminal/help/charts_advanced/charts_settings).

Trong danh sách indicator, kiểm tra **Moving Average: Period 14, Method Simple, Apply to Close, màu Red, nét liền 1 px**. Cả hai bản lưu đã có indicator này. Nếu hộp Properties có Shift, giữ 0 khi không có thiết lập khác được xác nhận; block MA đã đọc không ghi một trường shift riêng. SMA và Close là phương pháp/nguồn giá xác định, không suy ra chỉ từ hình đường đỏ. [MQL5 — Smoothing Methods](https://www.mql5.com/en/docs/constants/indicatorconstants/enum_ma_method), [Price Constants](https://www.mql5.com/en/docs/constants/indicatorconstants/prices).

Ảnh chỉ còn nút mắt của bảng rủi ro. Để tái tạo, giữ `Show_Position_Risk=true` rồi **bấm nút mắt bên phải** khi bảng đang hiện; không cần tắt module risk. Trạng thái thu gọn là biến của phiên, không có Input riêng trong preset; nạp/gắn lại EA có thể cần thu gọn lại.

Nếu ưu tiên dễ đọc hơn mức giống ảnh, thử riêng Width=480, Height=500, Font=10 cho panel trái; đây là biến thể đề nghị, **không có trong preset khớp mẫu**. Nó giảm xuống dòng/phân trang tùy DPI nhưng không bảo đảm một trang hoặc một số trang cụ thể.

#### 9.4.4. Những nội dung không được ép cho giống ảnh

- **Native:** ảnh ghi H1 trung tính, H4 trung tính và D1 giảm; `KHÔNG GIAO DỊCH` phù hợp với gate ba tầng. Bật lớp vẽ không tạo đồng thuận.
- **DNN:** ảnh hiển thị tăng 39,0%, giảm 42,7%, ngang 18,3%. Chênh lệch BUY–SELL xấp xỉ **3,7 điểm phần trăm**, thấp hơn ngưỡng **4 điểm phần trăm** (`Analysis_Minimum_DL_Margin=0.04`), giải thích lý do chưa có hướng DL đủ tách biệt. Không hạ ngưỡng chỉ để có mũi tên.
- **First-touch:** dòng “Chưa đủ mẫu để chia” là trạng thái dữ liệu/kiểm định, không phải một tỷ lệ cần điền bằng tay. Cùng preset có thể vẫn chờ model.
- **MSS/Breaker:** `MSS không xác nhận` không được đổi thành MSS đã xác nhận; chữ `BUY` của Breaker mô tả hướng vùng, không cấp quyền mở lệnh.
- **Lịch sử:** mỗi chart có journal riêng theo identity. Chart B vừa gắn EA có thể không có các BUY/SELL native trước đó của A; không chép mũi tên hoặc dùng tài khoản hiện tại để dựng xác nhận cũ.
- **Giá/thời điểm:** mức BSL/SSL, vùng BPR/OB, bias, số trang và phần trăm DNN phụ thuộc dữ liệu/asof. Mục tiêu là cùng phương pháp và bố cục, không đóng băng số liệu của ảnh.

#### 9.4.5. Trình tự áp dụng và nghiệm thu hai chart

1. Trên chart đích, kiểm tra đúng **XAUUSD H1** và lưu cấu hình hiện tại nếu cần quay lại. Vì B không có expert trong bản lưu, trước hết gắn **ICTSmartDecisionEngineEA** từ Navigator.
2. Trong **EA Properties → Inputs → Load**, chọn [preset tham chiếu](ICT_XAUUSD_H1_REFERENCE_20261127.set). Kiểm tra lại mapper, corner, risk, chi phí và các quyền trước khi xác nhận. Nạp Inputs khác làm EA khởi tạo lại. [MetaTrader 5 — Input parameters and presets](https://www.metatrader5.com/en/terminal/help/algotrading/trade_robots_indicators).
3. Chỉnh chart/MA theo phần 9.4.3, bật Auto Scroll ở B, đưa Chart Shift về mức của A và căn cùng zoom/kích thước cửa sổ. Giữ một MA, không gắn indicator ICT phụ để thay EA đang thiếu.
4. Chờ đủ dữ liệu H1/H4/D1 và peer; đọc reason trước khi kết luận thiếu tín hiệu. Thu gọn bảng rủi ro nếu muốn giống ảnh mẫu.
5. Đối chiếu **cùng nến đóng `asof`**, không chỉ cùng thời gian máy: ba tier, zone TF, peer/relation, trạng thái snapshot và source/event ID. Với historical BUY/SELL, xét thời điểm từng chart bắt đầu ghi journal.
6. Lưu ảnh riêng từng chart có cùng thang thời gian/giá và cùng phần dashboard. Bản so sánh này mới có bằng chứng ảnh cho A và cấu hình đã lưu cho B; chưa đánh dấu nghiệm thu visual hai chart.

Để dùng lại bố cục, có thể lưu **Template (.tpl)** sau khi cấu hình xong: template mang chart style, scale, indicator, EA/Inputs và cả graphical objects; **preset (.set)** chỉ mang Inputs ứng dụng. Khi dùng template phải kiểm tra EA/quyền và để engine dựng lại object phân tích theo chart đích, không xem object được chép là tín hiệu mới. [MetaTrader 5 — Templates and Profiles](https://www.metatrader5.com/en/terminal/help/charts_advanced/templates_profiles).

<a id="xu-ly-su-co"></a>

## 10. Xử lý sự cố theo triệu chứng

<a id="eurusd-h1-thieu-hien-thi"></a>

### 10.1. EURUSD H1 đã gắn EA nhưng ít thông tin hơn XAUUSD

**Kết luận:** EURUSD trong ảnh khoảng 09:44 ngày 27/11 **đã chạy ICTSmartDecisionEngineEA**. Bảng MTF, SMT với GBPUSD, vùng OB và DNN `TRAINING 12%` là bằng chứng trực tiếp. Nhận xét chart chưa gắn expert ở phần 9.4 chỉ áp dụng **tab XAUUSD H1 thứ hai trong profile đã lưu**, không áp dụng ảnh EURUSD này.

#### Bằng chứng và giới hạn đối chiếu

| Nguồn | Quan sát | Kết luận có thể rút ra |
| --- | --- | --- |
| Ảnh EURUSD H1 khoảng 09:44 | Trang 1/21; LTF H1 tăng, H4 trung tính, D1 giảm; SMT BULL với GBPUSD; có OB, PD; SSL/BSL báo `Chờ snapshot`; DNN đang học 12% | Không phải toàn bộ renderer bị hỏng. Một số lớp đã hoạt động; chưa có xác suất hoàn chỉnh |
| Ảnh XAUUSD H1 khoảng 09:18 | Trang 1/29; nhiều pool/sweep/breakout; DNN đã có tỷ lệ; first-touch vẫn chưa đủ mẫu | Hai symbol có số sự kiện và trạng thái học khác nhau. XAU cũng chưa sẵn sàng mọi model |
| Profile Default lưu khoảng 09:20 | Hai tab EURUSD và chart XAU tham chiếu đều có Smart EA; **296 tên/giá trị Inputs thực giống nhau** | Không có bằng chứng thiếu cờ bật lớp phân tích trong bản lưu. 16 tiêu đề nhóm không tính là Inputs |
| Payload chart EURUSD H1 thứ nhất ghi lúc 09:48:43 | Range schema 4, `reason_code=3` = `IR_NO_RANGE`, `valid=false`; range cũ còn `as_of=2026.11.25 23:00`. Unified hiện hành ở `2026.11.27 07:00` | Native không có snapshot vùng hợp lệ cho nến hiện hành; các pool cũ không được dùng để vẽ như dữ liệu mới |
| Payload tab EURUSD thứ hai lúc 09:48:40 | Tab này đã chuyển sang M5, range cũng có `IR_NO_RANGE` | Không dùng payload M5 sau đó để khẳng định chi tiết của ảnh H1 trước đó |
| Experts log khoảng 09:41–09:48 | Nhiều lần khởi tạo Smart EA cùng symbol khi đổi M5/M15/H1/H4 | Phù hợp với việc quá trình học bị bắt đầu lại. Một ảnh `12%` chưa chứng minh model bị treo |

Mốc `as_of` ở đây là thời gian nến theo dữ liệu broker. Mốc ghi file/log là thời gian máy; không coi chúng là cùng múi giờ. Profile đã lưu và payload đọc sau ảnh không chứng minh toàn bộ Inputs hoặc trạng thái trong RAM tại đúng thời điểm chụp.

#### Nguyên nhân đã xác định trong luồng mã

1. **Native chưa dựng được cấu trúc/range hiện hành.** `IR_NO_RANGE` có thể đến từ thiếu cặp swing đã xác nhận ở HTF/MTF/LTF hoặc biên HTF không đạt chronology/độ rộng. Bản cũ gộp chúng thành `Confirmed structural leg unavailable in retained history`. Chưa đủ bằng chứng để khẳng định riêng D1, H4 hay H1 là tầng thất bại trong ảnh.
2. **Lý do lỗi gốc bị che mất.** Sau khi range engine trả lỗi, adapter và bước reconcile lại gán `range.reason = decision.reason`. Payload vì vậy giữ mã `IR_NO_RANGE` nhưng chữ lại thành `DATA INSUFFICIENT... / direction conflict`. Đây là lỗi chẩn đoán đã sửa, không phải bằng chứng terminal thiếu cả ba series.
3. **First-touch chờ nhưng không giải thích nguyên nhân.** Nhánh phase 0 thoát khi native invalid và giữ chữ `Chờ snapshot`. Sweep focus cũng chỉ báo chờ chung. Người dùng không biết đang tải lịch sử, chưa có swing hay cần khởi tạo lại sau sửa lịch sử.
4. **Dòng trạng thái và bảng khó đọc.** Badge cũ nhét nhiều dòng vào một `OBJ_LABEL`; ảnh thể hiện chữ dính trên một hàng. Bảng 320×420, font 11 phải phân trang; `1/21` không có nghĩa chỉ có một trang dữ liệu. Những nhóm sau còn nằm ở các trang kế tiếp.

`KHÔNG GIAO DỊCH` là kết quả riêng của gate native: H1 tăng, H4 trung tính, D1 giảm chưa cho phép xác nhận cùng hướng. Nó không phải lệnh ẩn tất cả overlay. [Renderer unified](../Include/ICTUnifiedRenderer.mqh) vẫn giữ bằng chứng độc lập hợp lệ; [renderer range](../Include/ICTRangeRenderer.mqh) loại object từ snapshot native invalid. BPR, breaker, MSS và sweep chỉ xuất hiện khi có sự kiện thật đủ điều kiện ở cửa sổ/khung đang xem.

#### Bản vá ngày 27/11 giải quyết gì?

| Thay đổi | Kết quả mong đợi | Nguồn |
| --- | --- | --- |
| Giữ `range.reason` khi native invalid; xóa khả năng đề xuất từ range đó | Mã và chữ lỗi không còn mâu thuẫn; pool cũ không trở thành kế hoạch được duyệt | [Range types](../Include/ICTRangeTypes.mqh), [adapter](../Include/ICTUnifiedDecisionAdapter.mqh), [EA](../Experts/ICTDecisionSupportEA.mq5) |
| Yêu cầu lịch sử cho cả ba tier; báo số nến thực/240; tách lỗi swing HTF/MTF/LTF và geometry HTF | Phân biệt thiếu dữ liệu với chưa có cấu trúc được xác nhận | [Range engine](../Include/ICTRangeEngine.mqh) |
| Đưa trạng thái native và lý do lên đầu dashboard; ghi `ICT native range... valid=... code=... asof=...` khi trạng thái thay đổi | Thấy nguyên nhân trước các phần giải thích dài; có log để đối chiếu chart | [Dashboard](../Include/ICTUnifiedRenderer.mqh), [EA](../Experts/ICTDecisionSupportEA.mq5) |
| First-touch/sweep focus dùng lý do gốc; chặn dự báo từ snapshot lệch nến hiện hành | Không hiện tiến độ replay che mất lỗi native; không giữ dự báo cũ khi nguồn mất hợp lệ | [Statistics](../Include/ICTStatisticalDashboard.mqh), [sweep focus](../Include/ICTSweepFocusRenderer.mqh) |
| Badge tách thành từng label, wrap theo bề rộng, tối đa 6 dòng, giữ nội dung đầy đủ trong tooltip | Dễ đọc header, tiến độ và lý do; giảm chữ dính/cắt | [Statistics renderer](../Include/ICTStatisticalDashboard.mqh) |

Bản vá cải thiện chẩn đoán và cách trình bày. Nó không tạo một dealing range, sweep, MSS, Entry/SL/TP hay phần trăm còn thiếu bằng cách nới điều kiện. DNN giá đóng và first-touch là hai bài toán độc lập; DNN học xong không tự làm native range hợp lệ.

#### Quy trình xử lý trên EURUSD

1. **Ổn định chart ở EURUSD H1**, nạp bản EX5 đã biên dịch một lần rồi giữ nguyên symbol/TF/Inputs trong khi học. Không đổi khung liên tục để kiểm tra tiến độ. Đọc log khởi tạo mới để xác nhận chart đã nạp bản vá; hash file trên đĩa chưa chứng minh bản trong RAM.
2. **Giữ cùng phương pháp với XAU:** `AutoTimeframeMapping=true`, `LTFOverride/MTFOverride/HTFOverride=CURRENT`, `Chart_Zone_Timeframe=CURRENT`, `SMT_Timeframe_Mode=AUTO_ALL`, hai slot `AUTO`. EURUSD tự chọn GBPUSD/DXY theo map; không cố định XAGUSD như cặp của vàng. Giữ các cờ liquidity/structure/SMT/OB/FVG/BPR/sweep đang bật. Bản lưu hiện đã đáp ứng; không cần nạp đè 296 Inputs chỉ để thử.
3. **Đọc dòng native đầu bảng hoặc Experts log mới:**
   - `Incomplete... HTF/MTF/LTF x/240`: mở các chart H1/H4/D1 để đồng bộ; kiểm tra số nến và giới hạn Max bars. W1/MN1 còn được dùng cho pool ngày/tuần/tháng trước. `CopyRates` có thể trả thiếu trong lúc tải/build series và lần gọi sau mới đủ. [MQL5 — CopyRates](https://www.mql5.com/en/docs/series/copyrates).
   - `HTF/MTF/LTF confirmed swings unavailable`: xem đúng tầng ghi trong lý do; cần đủ các pivot được xác nhận trên nến đóng. Tăng số nến tải không bảo đảm tạo được cặp pivot hiện hành; giữ chờ nếu cấu trúc chưa hợp lệ.
   - `Confirmed HTF range unavailable...`: kiểm tra hai mốc biên, thời điểm xác nhận và độ rộng theo tick của EURUSD. Không chép giá vàng hoặc hạ độ rộng chỉ để xuất hiện vùng.
   - `history revised`, `endpoints moved backward` hoặc `replay gap`: lưu bằng chứng, đồng bộ lại lịch sử rồi khởi tạo EA một lần để replay; nếu lỗi lặp lại, kiểm tra nguồn dữ liệu và chronology trước khi tiếp tục.
4. **Theo dõi DNN riêng.** Tiến độ cần tăng qua nhiều lần timer khi chart ổn định. Sau khi học xong vẫn có thể chưa qua baseline, margin hoặc miền feature; đọc lý do tương ứng. Không áp mốc thời gian hoàn thành cố định cho mọi máy/symbol.
5. **Đọc đủ bảng:** dùng `>`/`<`, bấm tiêu đề nhóm để thu gọn và mở nút mắt của bảng rủi ro nếu cần. Có thể thử `Dashboard_Width=420`, `Dashboard_Height=440`, `Dashboard_Font_Size=10`, `Dashboard_Y=28` để giảm wrap; đây là lựa chọn bố cục, không sửa `IR_NO_RANGE`.
6. **Nghiệm thu theo trạng thái:** cả hai chart phải có cùng nhóm chức năng và báo rõ `sẵn sàng/chờ/đã tắt`, không bắt buộc cùng số trang, pool hay mũi tên. Khi native có snapshot khớp nến đóng mới nhất, mới kiểm tra source pool/event ID và object thanh khoản. Chỉ nghiệm thu first-touch phần trăm sau khi đạt kiểm định riêng.

**Triển khai:** đã sao lưu EX5 cũ và copy [Smart EX5 mới](../Experts/ICTSmartDecisionEngineEA.ex5) vào đúng thư mục `MQL5/Experts/ict_engine_EA` của terminal tham chiếu. SHA-256 hai bản khớp: `FB2AE63FAF2BC4064B71D8CA7D56F39B7DFAFF2618C5C6B7909B1DBB02D5C690`. Đây là binary dùng chung cho các chart gắn Smart EA, giữ nhãn phiên bản nguồn 1.11. Lần kiểm tra sau copy không có process `terminal64` đang chạy và chưa có dòng log chẩn đoán mới; cần mở MT5 để nạp và quan sát bản vá.

**Phạm vi kiểm chứng:** fixture và compile được ghi ở phần 11/13. Chưa có ảnh EURUSD sau khi nạp bản vá. Kết nối điều khiển MT5 cũng không khả dụng trong lần chẩn đoán; chưa đánh dấu renderer thực tế hoặc việc tự phục hồi `IR_NO_RANGE` là PASS. Mở lại MT5, giữ EURUSD H1 ổn định và đọc lý do native mới là bước nghiệm thu còn lại.

### 10.2. Bảng tra nhanh

| Triệu chứng | Kiểm tra theo thứ tự | Hành động phù hợp |
| --- | --- | --- |
| `Invalid unified settings` / EA không khởi tạo | Thứ tự LTF/MTF/HTF; tổng trọng số OB=100; ngưỡng; peer trùng nhau hoặc trùng symbol chính | Sửa giá trị sai theo Inputs; đọc log khởi tạo |
| `DATA INSUFFICIENT` | Đủ tier không; đủ nến từng TF chưa; swing có đủ right bars; timestamp có khớp không | Chờ đồng bộ/lịch sử; W1/MN1 giảm tầng không thể tự sinh tầng thứ ba |
| HTF trung tính hoặc MTF xung đột | Bias và structure riêng từng tầng | Giữ trạng thái chờ; phân tích sớm nếu có vẫn là lớp tham khảo |
| SMT `N/A` dù peer có trên Market Watch | Tên thực, quote/tick, series cùng TF, hai cửa sổ tương quan, lệch pivot | Mở chart peer/TF, đợi đồng bộ, dùng tên MANUAL đúng; không ép dấu relation để tạo tín hiệu |
| Một peer hoạt động, peer còn lại N/A | Readiness/relation và tên của từng slot | Xử lý slot lỗi riêng; không kết luận SMT toàn bộ đã mất |
| `SMT payload journal corrupt/unavailable` | Quyền đọc/ghi Files, journal đúng identity/version, log phục hồi | Giữ bản sao, điều tra rồi tái tạo theo quy trình kiểm thử; không xóa file mù để né gate |
| Chart không có BUY/SELL sau khi gắn EA | Loại mũi tên; gate native; thời điểm bắt đầu journal; `ShowConfirmedSignals` | Chart mới không backfill native 60 nến từ tài khoản hiện tại; chờ sự kiện mới |
| WATCH giữ lâu hoặc vừa thành CONFIRMED | Trigger, dữ liệu đến muộn, risk, thời điểm `observed` | Đọc chronology và reason; WATCH được phép đánh giá lại, bản xác nhận cũ giữ nguyên |
| OB có trong dashboard nhưng không thấy zone | `Chart_Zone_Timeframe`, `Context_Show*`, score/grade, lifecycle, giới hạn 12 zone | Chọn TF nguồn đang phân tích; kiểm tra strong-only và vùng bị lọc |
| Không có SWEEP #2 | Cùng pool/side/LTF chưa; có xuyên và reclaim chưa; rearm; giới hạn nhãn | Chạm lần hai chưa đủ là sweep #2; xem event ID và trạng thái |
| DNN hoặc first-touch chưa có % | Model bật, đủ train/calibration/test, cutoff, baseline, feature domain; first-touch còn cần pool parity | Giữ thông báo chờ; không dùng % hướng close thay % chạm trước |
| EURUSD có OB/SMT nhưng thiếu sweep, SSL/BSL báo chờ | Native `valid`, `reason_code`, `asof`; đọc lỗi swing/tier thay vì chỉ lý do quyết định | Theo [quy trình EURUSD](#eurusd-h1-thieu-hien-thi); không nới gate để bắt chước số sự kiện XAU |
| `TARGET UNAVAILABLE` | Pool đích còn hợp lệ, đúng phía, ID và giá TP1 | Chờ target; không tự đặt TP theo bội RR để vượt gate |
| `RISK FILTER FAIL` | Bảo vệ, quote <=10 giây, spread, SL, phí, net RR, pending, ngân sách tổng/ngày | Sửa nguyên nhân thực; không tăng trần để thử có tín hiệu |
| Bảng vẫn ở Y=80 hoặc mô tả cũ | EX5 đang nạp, Inputs chart, preset và thời điểm reload | Cập nhật đúng binary/Inputs rồi đối chiếu lại; không suy từ file đã copy |
| Indicator khác EA hoặc vẽ trùng | Cùng chart/symbol/TF; snapshot mới, schema/revision, producer hiện diện | Đối chiếu bridge; consumer không dùng publication dở để tự xác nhận thay thế |

Khi lưu bằng chứng lỗi, ghi **symbol broker, EA/phiên bản, chart TF, ba tier thực, `asof`, reason đầy đủ và ID sự kiện/tín hiệu**. Với lỗi risk ghi thêm trạng thái bảo vệ và phạm vi toàn tài khoản; với lỗi hình ảnh cần ảnh thấy cả chart, nhãn và hai bảng.

<a id="kiem-chung"></a>

## 11. Bằng chứng và checklist nghiệm thu

### 11.1. Những gì đã được đối chiếu trong lần rà soát tài liệu này

| Hạng mục | Bằng chứng có sẵn | Kết luận được phép rút ra |
| --- | --- | --- |
| Thuật toán và diagnostic thuần ngày 02/12 | [Core fixture report](../Tests/Reports/ICT_UNIFIED_CORE_FIXTURES.txt), UTC `2026-12-02T01:12:54.1351062Z`, `checks=687 failures=0` | Thêm vào runner các fixture PD Array, lịch sử sweep và codec range; sửa kỳ vọng chữ hoa BREAKER và dữ liệu HTF bị alias trong adapter. Kiểm tra 90/91 nến, nghỉ phiên, #3, MN1, dữ liệu tương lai, toggle, HTF và schema 5; không phải runtime MT5 |
| Thuật toán và diagnostic ngày 27/11 (lịch sử) | Mốc 627/627 được giữ tại phần 13.3; đường dẫn core report ở trên hiện đã chứa kết quả 02/12 | Không dùng timestamp/hash của lần 27/11 để xác nhận bản nguồn mới |
| Biên dịch tiếp tục ngày 02/12 | [Manifest nguồn/binary/log](../Tests/Reports/ICT_CONTINUATION_20261202.json); 30 log hậu tố `continuation_20261202.compile.log`, ví dụ [Smart](ICTSmartDecisionEngineEA.continuation_20261202.compile.log), [DecisionSupport](ICTDecisionSupportEA.continuation_20261202.compile.log), [indicator](SmartRiskDashboard.continuation_20261202.compile.log), [sweep fixtures](ICTSweepFocusTests.continuation_20261202.compile.log) | 30/30 chương trình: 0 lỗi, 0 cảnh báo. 112 nguồn MQL và 30 EX5 khớp SHA-256 với package build cô lập; EX5 đã cập nhật trong workspace, chưa copy/nạp vào terminal đang sử dụng |
| Sweep display ngày 04/12 | 30 log hậu tố `sweep_display_20261204.compile.log`, ví dụ [Smart](ICTSmartDecisionEngineEA.sweep_display_20261204.compile.log), [DecisionSupport](ICTDecisionSupportEA.sweep_display_20261204.compile.log), [unified fixtures](ICTUnifiedTests.sweep_display_20261204.compile.log), [sweep fixtures](ICTSweepFocusTests.sweep_display_20261204.compile.log) | 30/30 compile: 0 lỗi, 0 cảnh báo. Log chỉ chứng minh biên dịch; fixture spacing trong thay đổi hiện tại chưa được thực thi và chưa có nghiệm thu chart MT5 |
| Biên dịch bản vá ngày 27/11 | 30 log hậu tố `eurusd_display_20261127.compile.log`; ví dụ [Smart](ICTSmartDecisionEngineEA.eurusd_display_20261127.compile.log), [DecisionSupport](ICTDecisionSupportEA.eurusd_display_20261127.compile.log), [diagnostics](ICTUnifiedDiagnosticTests.eurusd_display_20261127.compile.log) | Chạy mới: toàn bộ 30 chương trình có `Result: 0 errors, 0 warnings`; không attach hoặc chạy expert bởi lệnh compile |
| Biên dịch ngày 26/11 | 30 log hậu tố `second_sweep_20261126.compile.log`; ví dụ [Smart](ICTSmartDecisionEngineEA.second_sweep_20261126.compile.log), [DecisionSupport](ICTDecisionSupportEA.second_sweep_20261126.compile.log), [indicator](SmartRiskDashboard.second_sweep_20261126.compile.log) | Cả 30 log có `Result: 0 errors, 0 warnings`; là log build sẵn có, không phải lần compile mới của đợt sửa tài liệu |
| Account-free Verify toàn bộ | [ICT_VERIFICATION.json](../Tests/Reports/ICT_VERIFICATION.json), ngày 09/11, 167 core checks và 57 runner regressions trong lần đó | Verify lịch sử đạt; các trường MetaTraderRuntime/MarketBacktest/BrokerExecution là `NotRun` |
| Replay ML chẩn đoán | [JSON ngày 23/11](../Tests/Reports/ICT_ANALYTICAL_MARKET_20261123.json) | Có ứng viên phân tích theo TF; `NativeLiveChartVerified=false` |
| So sánh chart và preset ngày 27/11 | [Ảnh mẫu, hai profile đã lưu và cấu hình tại phần 9.4](#cau-hinh-anh-xauusd-h1); [preset 296 Inputs](ICT_XAUUSD_H1_REFERENCE_20261127.set) | Phân biệt được chart có/không có EA, scroll/shift và MA; chưa nghiệm thu visual chart B hay nạp preset trong MT5 |
| Cập nhật Smart EX5 ngày 27/11 | Binary workspace và bản copy vào terminal có cùng SHA-256 `FB2AE63F…02D5C690`; đã giữ bản sao EX5 trước cập nhật | Xác nhận file trên đĩa; MT5 đang tắt tại lúc kiểm tra, chưa xác nhận bản nạp trong RAM hoặc ảnh sau sửa |
| Tester/runtime ban đầu | [Báo cáo runtime ngày 09/11](../Tests/Reports/ICT_RUNTIME_20261109.md) | Lần chạy cô lập đó thiếu account; không có PASS runtime từ lần đó |
| Hình ảnh và broker cho luồng mới | Các bàn giao 20–24/11 vẫn ghi hạn chế native chart/demo | Chưa đủ bằng chứng nghiệm thu; không suy live PASS từ hash, compile hoặc C# replay |

Adapter core loại các hàm truy cập market/history/files hoặc dùng stub giới hạn cho diagnostic. Hash khớp chỉ xác nhận các module được report liệt kê; không chứng minh mọi fixture, renderer, binary và môi trường terminal đều đã khớp. Lần chỉnh tài liệu này không thực hiện deploy, chạy giao dịch hoặc tạo kết quả backtest mới.

### 11.2. Checklist nghiệm thu chức năng trên MT5

Các kịch bản dưới là **việc cần thực hiện/thu bằng chứng**, chưa được đánh dấu đạt bằng fixture thuần.

| Mã | Kịch bản phải kiểm tra | Điều kiện chấp nhận / bằng chứng cần lưu |
| --- | --- | --- |
| A01 | AUTO trên các period, MANUAL hợp lệ/sai thứ tự | Khớp bảng mapper; sai cấu hình bị từ chối; W1/MN1 không có xác nhận ba tầng giả |
| A02 | Chart TF khác LTF override | Tier giữ đúng nguồn; AUTO SMT có chart TF riêng khi cần, không nhân đôi layer |
| A03 | Nến HTF/MTF chưa đóng, MN1 và thời điểm pivot | Không dùng tương lai; confirmation không xuất hiện trước khi đủ right bars; tháng lịch đúng |
| A04 | SMT thuận/nghịch, cực trị từ cả primary/peer | Hướng trên primary, pivot/time/relation đúng, peer độc lập |
| A05 | Peer thiếu history, correlation đổi dấu, tắt slot, OFF/MANUAL | N/A/NONE/conflict rõ; không giả dữ liệu; bật required có veto đúng |
| A06 | Cửa sổ SMT và lịch sử tín hiệu | Kiểm tra đúng biên 60 chart bars so với 60 LTF bars khi hai TF khác nhau |
| A07 | OB reversal/continuation và bảy trọng số | Tổng đúng 100; thiếu gate không STRONG; confirmation score không thay sau này |
| A08 | OB touch nhiều nến, rời rồi chạm lại, mitigation/invalidation/expiry | Touch count và điểm hiện tại đúng; zone kết thúc không còn được chọn làm active |
| A09 | Sweep/breakout/false breakout/retest hai chiều | ID/TF/time đúng; count không lặp; broken/consumed không tự trở lại fresh |
| A10 | Sweep #1/#2/#3+, nhiều pool và giới hạn nhãn | Cặp cùng pool đọc được; touch thường không thành sweep; không nối hai pool khác nhau |
| A11 | WATCH, nâng xác nhận cùng nến, live risk đổi, restart | Quan sát muộn có `observed`; bản xác nhận không đổi; live veto vẫn hiện; không tạo xác nhận giả từ trạng thái account hiện tại |
| A12 | Journal hỏng, mất quyền ghi, publication dở/stale | Không phát tín hiệu mới thiếu toàn vẹn; consumer không dùng snapshot cũ/sai TF để xác nhận |
| A13 | Hai EA và indicator trên cùng dữ liệu | Phân loại nhánh nguồn; shared ID/time/giá phải khớp nơi dùng chung; khác biệt legacy được giải thích |
| A14 | Risk tại biên 3%/6%, pending, thiếu SL, thắng trong ngày, restart | Veto và mẫu số đúng; ngân sách thắng không được hoàn; nguồn history SL thiếu được chặn |
| A15 | Chart sáng/tối, chart nhỏ, nhiều object, reload Inputs | Không che nhãn quan trọng; tooltip đủ; bảng risk 5 mục, không phân trang; ảnh trước/sau restart |
| A16 | DNN, experimental, first-touch và dữ liệu thiếu | Nhãn bài toán/horizon đúng; không trộn xác suất; không dùng feature/native context tương lai |

Bộ thị trường nghiệm thu cần ít nhất các nhóm mà broker có dữ liệu: EURUSD/GBPUSD, vàng/bạc và một chỉ số, trên M1/M5/M15/H1; thêm D1/W1/MN1 để kiểm tra giảm tầng và tháng lịch. Tên symbol phải lấy từ broker, không thay alias bằng giả định.

### 11.3. Lệnh kiểm chứng và giới hạn của từng lệnh

Chạy từ thư mục gốc dự án. Các lệnh sau dành cho người thực hiện kiểm chứng; việc liệt kê không có nghĩa chúng đã được chạy lại trong lần rà soát này.

```powershell
# Hàm MQL thuần qua adapter C#: không mở terminal giao dịch.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\RunICTCoreFixtures.ps1

# Account-free Verify: runner + core + prepare + các build trong runner.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\RunICTTests.ps1 -Mode Verify

# Compile toàn bộ nguồn bằng runtime đã chuẩn bị; tag để tách log mới.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\CompileICT.ps1 -LogTag mtf_review -TimeoutSeconds 120

# Chỉ chạy khi runtime Tester đã được cấu hình phù hợp.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\RunICTTests.ps1 -Mode Run -Expert ICTUnifiedTests -TimeoutSeconds 60
```

Nguồn lệnh: [core runner](../Tests/RunICTCoreFixtures.ps1), [test runner](../Tests/RunICTTests.ps1), [compile runner](../Tests/CompileICT.ps1). Sau mỗi lần chạy, lưu exit code, ngày giờ, log mới, scope, source/binary hash phù hợp và số assertion thực thi. Nếu Tester không bắt đầu hoặc không có assertion, kết quả là chưa xác minh, kể cả process thoát mã 0.

Với nhãn first-touch/TP–SL cùng nến, OHLC không chứng minh thứ tự xảy ra. Khi dùng chế độ real ticks vẫn phải kiểm tra coverage: MetaTrader có thể sinh tick cho phút thiếu tick thật. Báo rõ model tick, nguồn và khoảng thiếu trước khi kết luận. [MetaTrader 5 — Real and Generated Ticks](https://www.metatrader5.com/en/terminal/help/algotrading/tick_generation).

<a id="lo-trinh"></a>

## 12. Lộ trình hoàn thiện có đầu ra nghiệm thu

Đây là backlog đề xuất sau nghiên cứu; chưa phải thay đổi đã triển khai trong lần sửa tài liệu.

| Ưu tiên | Việc cần làm | Phụ thuộc | Hoàn thành khi |
| --- | --- | --- | --- |
| P0-1 | Nghiệm thu luồng Smart → journal → bridge → indicator trên MT5 | Build/hash/Inputs đồng bộ, runtime có dữ liệu | Có log/ảnh cho A01–A16; ID/time/giá đúng; lỗi dữ liệu/risk vẫn được chặn |
| P0-2 | Chuẩn hóa provenance, session và coverage | Broker, timezone theo thời kỳ, lịch phiên, loại giá, tick/spread/chi phí | Phân loại được gap đóng phiên và gap thiếu; local/Python dùng cùng chính sách mẫu |
| P0-3 | Hoàn thiện cơ chế ngày bền vững | Định nghĩa Equity đầu ngày, nạp/rút và phạm vi controller | Snapshot/latch qua restart, không mở lại sau lần chạm ngưỡng theo policy đã chọn; demo biên đầy đủ |
| P1-1 | Đối chiếu parity Smart với DecisionSupport | Cùng dữ liệu as-of, cấu hình, event contract | Mỗi khác biệt được giải thích theo nhánh; không gộp số liệu hai engine sai nguồn |
| P1-2 | Làm rõ nhu cầu range độc lập từng TF | Định nghĩa source TF/event TF và state ownership | Nếu yêu cầu ba state machine, có ba luồng riêng với ID/lifecycle/replay; không coi overlay là đủ |
| P1-3 | Dataset native cho setup và second-sweep | P0-2, event/pool identity ổn định | Có availability/confirmed/observed time, target riêng, censoring và log dự báo trước outcome |
| P1-4 | Đo tải và chất lượng giao diện | P0-1, bộ chart đại diện | Có CPU/RAM/latency cold-start/retrain/update; ảnh không che nội dung/không vẽ trùng; đơn vị khoảng cách sweep thống nhất giữa bảng và tài liệu |
| P2-1 | So logistic/DNN hiện tại với TCN32 | P1-3, baseline cùng cohort, chia thời gian đúng | Báo đủ fold, baseline, calibration, trial và holdout; chỉ chọn model khi có cải thiện có căn cứ |
| P2-2 | ONNX và shadow dùng chung hai EA | Model đóng băng, feature schema, P1-1 | Python–ONNX–MQL khớp trong dung sai đã định; đo runtime; lỗi model không làm bỏ gate native |
| P3 | Model lớn hơn hoặc pretrained | Bằng chứng P2 còn thiếu năng lực cụ thể | Có ích bổ sung trên cùng holdout; lợi ích đủ so chi phí, tải và độ phức tạp |

Nên hoàn thành P0 trước khi dùng điểm hay xác suất để tăng quy mô rủi ro. Compile sạch và thêm nhiều fixture không thay thế việc chứng minh dữ liệu đúng, trạng thái vận hành đúng và kết quả ngoài mẫu sau chi phí.

<a id="tai-lieu-lich-su"></a>

## 13. Tài liệu nguồn, lịch sử và quy tắc cập nhật

### 13.1. Bản đồ tài liệu nội bộ

| Tài liệu | Dùng để tra cứu | Lưu ý phiên bản |
| --- | --- | --- |
| [Bàn giao MTF 09/11](MASTER_MTF_DELIVERY_20261109.md) | Yêu cầu gốc, mapping, SMT, OB, journal và baseline | Trần 2%, mô tả WATCH và số fixture trong đó là lịch sử |
| [Bổ sung MTF 10/11](MASTER_MTF_DELIVERY_20261110.md) | Chart SMT bổ sung, display window, source/event TF, giới hạn range | Giữ phân biệt nhiều overlay với nhiều state machine |
| [ML Prediction EA](ML_PREDICTION_EA.md) | Tham khảo ML/DL và tích hợp dự báo | Phân biệt file prediction ngoài với model local |
| [Nghiên cứu học sâu](DEEP_LEARNING_ADVISORY_20261120.md) | First-touch, second-sweep, gap policy và lộ trình TCN | TCN/Transformer vẫn là đề xuất; mô tả khoảng cách sweep bằng số nến cần đối chiếu lại vì bảng hiện ghi phút |
| [Liquidity Sweep/MSS](LIQUIDITY_SWEEP_MSS_20261120.md) | Nhãn sweep, MSS sau sweep, ưu tiên H1, lịch sử hiển thị | Kiểu untouched mới nhất là nét đứt 1 px theo cập nhật 1.08 |
| [Analytical Consensus](ANALYTICAL_CONSENSUS_20261123.md) | Sáu nhóm bằng chứng và phân tích sớm | Ngưỡng 60/3/2 ban đầu đã được thay bằng 55/2/1 trong nguồn 1.10+ |
| [DL Signal Diagnosis](DL_SIGNAL_DIAGNOSIS_20261123.md) | Replay 10 symbol, cutoff, experimental và giới hạn chart | Ứng viên replay không phải kết quả giao dịch |
| [Risk Policy](RISK_POLICY.md), [Configuration](CONFIGURATION.md) | Công thức risk, hai chốt ngày, quyền và preset | Một số đoạn còn ghi 12 dòng; nguồn hiện tại và phần 9 của tài liệu này xác nhận 5 mục chính |
| [Feature Matrix](FEATURE_MATRIX.md), [audit OB/SMT](GAP_ANALYSIS_OB_SMT.md) | Bối cảnh audit và đường legacy | Không dùng các dòng “chưa có” cũ làm hiện trạng nhánh Smart |

### 13.2. Nguồn bên ngoài đã kiểm tra

Các nguồn này xác nhận hành vi nền tảng hoặc cơ sở phương pháp; không chứng minh chiến lược ICT có lợi nhuận. Bảy nguồn nghiên cứu nền được kiểm tra ngày 26/11; năm nguồn cấu hình chart/preset/MA bổ sung ngày 27/11/2026.

| Nguồn chính thức / công trình gốc | Phần được sử dụng |
| --- | --- |
| [MQL5 — CopyRates](https://www.mql5.com/en/docs/series/copyrates) | Bar 0 đang chạy, chọn theo open time, trả thiếu dữ liệu khi chưa sẵn sàng |
| [MQL5 — Organizing Data Access](https://www.mql5.com/en/docs/series/timeseries_access) | Đồng bộ nhiều symbol/TF và retry theo event |
| [MQL5 — MqlRates](https://www.mql5.com/en/docs/constants/structures/mqlrates) | Tách tick volume, real volume và spread |
| [MQL5 — OrderCheck](https://www.mql5.com/en/docs/trading/ordercheck) | Kiểm tra request không bảo đảm thực thi thành công |
| [MetaTrader 5 — Real and Generated Ticks](https://www.metatrader5.com/en/terminal/help/algotrading/tick_generation) | Bid/Ask, tick thật/tick sinh và khoảng coverage thiếu |
| [MQL5 — Running an ONNX model](https://www.mql5.com/en/docs/onnx/onnx_mql5) | Khả năng load, đặt shape, inference và giới hạn vận hành model |
| [Bai, Kolter, Koltun — Sequence Modeling, 2018](https://arxiv.org/abs/1803.01271) | Cơ sở so sánh mô hình convolutional/recurrent, không phải nghiên cứu lợi nhuận broker |
| [MetaTrader 5 — Chart Settings](https://www.metatrader5.com/en/terminal/help/charts_advanced/charts_settings) | Màu nến/nền, grid, foreground, Auto Scroll, Chart Shift và scale |
| [MetaTrader 5 — Templates and Profiles](https://www.metatrader5.com/en/terminal/help/charts_advanced/templates_profiles) | Phạm vi template và vị trí profile; template còn mang EA/indicator/object |
| [MetaTrader 5 — Expert Advisors and Custom Indicators](https://www.metatrader5.com/en/terminal/help/algotrading/trade_robots_indicators) | Gắn EA, Save/Load Inputs và khởi tạo lại khi thay tham số |
| [MQL5 — Smoothing Methods](https://www.mql5.com/en/docs/constants/indicatorconstants/enum_ma_method) | Phân biệt Simple, Exponential và các phương pháp MA khác |
| [MQL5 — Price Constants](https://www.mql5.com/en/docs/constants/indicatorconstants/prices) | Ý nghĩa nguồn giá Close của indicator |

### 13.3. Nhật ký các mốc đã bàn giao

| Mốc | Nội dung | Bằng chứng và giới hạn tại mốc đó |
| --- | --- | --- |
| 08/11 — audit trước nâng cấp | Thiếu mapper thống nhất, SMT đa layer, Strong OB theo đặc tả, lịch sử tập trung | Baseline detector compile sạch; không có Tester PASS. Các nhận xét thiếu triển khai thuộc audit thời điểm này |
| 09/11 | Tích hợp mapper, SMT hai peer, Strong OB, signal/history và snapshot | 167 core checks, 57 runner regressions, 22 chương trình compile sạch; runtime thiếu account |
| 10/11 | Chart SMT bổ sung, window chart và source/event ID | 170 core checks; 22 compile sạch; vẫn thiếu nghiệm thu visual/market |
| 20/11 — 1.04/1.05 | Local ML/DL, sweep focus và MSS/DL quanh reclaim | Mốc sweep 436 core checks; TCN còn nghiên cứu; chưa có visual acceptance đầy đủ |
| 22/11 — 1.06 | Nâng dashboard lên Y=60, mũi tên sweep nhỏ, ưu tiên thuận H1 | 458 core checks; compile sạch; có lịch sử copy/hash hai EA, cần reload/Inputs phù hợp |
| 22/11 — 1.07 | Untouched và model first-touch riêng | 498 core checks; có manifest cài đặt lịch sử, chưa quan sát đủ fit/chart broker |
| 23/11 — 1.08 | Untouched chuyển nét đứt 1 px, first-touch có nhãn chart | Compile hai EA/indicator sạch; chưa nghiệm thu hình ảnh MT5 cho thay đổi |
| 23/11 — 1.09 | Bối cảnh lên đầu, phân tích sớm sáu nhóm | 546 core checks; ngưỡng lúc đó 60/3/2, được sửa ở mốc sau |
| 23/11 — 1.10 | DNN tham khảo, ngưỡng 55/2/1, reserve/replay và diagnostic | 568 core checks, 352 ứng viên replay; có lịch sử copy/hash 1.10, native chart chưa xác minh |
| 24/11 — 1.11 / Auto Trader 1.31 | Risk 3%/6%, pending/ngân sách, bảng rủi ro một trang | 616 core checks; 30 compile sạch; chưa có nghiệm thu broker/demo, daily latch còn thiếu |
| 26/11 — snapshot được rà soát | Ngữ cảnh sweep #2, ưu tiên cặp nhãn #1/#2 và cập nhật ma trận này theo nguồn | Report hiện có 618/618; 30 log compile sạch; không có xác suất second-sweep hay nghiệm thu runtime mới được tạo bởi lần sửa tài liệu |
| 27/11 — so sánh hai chart H1 | Đối chiếu ảnh mẫu với hai chart XAUUSD H1 trong profile Default; tạo preset 296 Inputs và hướng dẫn chart/MA | EX5 trên đĩa khớp workspace; B chưa có expert trong bản lưu, khác scroll/shift; chưa áp dụng preset hoặc xác minh visual B |
| 27/11 — EURUSD thiếu lớp thanh khoản | Đối chiếu ảnh EUR/XAU, 296 Inputs, log và payload; sửa lỗi che reason native, thêm chẩn đoán từng tier, kiểm tra freshness và wrap badge; sao lưu/cập nhật Smart EX5 vào terminal | `IR_NO_RANGE` được xác định ở payload EURUSD; **627/627 core**, **30 compile sạch**, hash EX5 cài đặt khớp; MT5 đang tắt, chưa có ảnh sau bản vá hoặc bằng chứng tự phục hồi cấu trúc |
| 30/11 — sweep #2 90 nến và ma trận PD Array/DL | Hiển thị sweep #2 cùng pool tối đa 90 nến sau #1 và ghi bộ đếm lên chart/dashboard; thêm ma trận tối đa 12 FVG/OB/Breaker/BPR theo vị trí dealing range, cạnh xác suất DNN hướng giá hiện hữu với nhãn phạm vi đúng; bridge schema 5 | SHA256: `ICTSweepSequence.mqh` BDDB0D0C59A8DBC32FE3BEB667CFA14CA831FA3530B91A86C413E611124E299B; `ICTRangeTypes.mqh` 22FF1ADB67725B9AD38FC069022DCDED595443C51422C68176172B471C1E01DD; `ICTRangeBridge.mqh` 455D66BD9CB66AD0570DA026195E2E11440963039FA07CED8CE11397DB535037; `ICTRangeRenderer.mqh` BA7AFC91772A779F67B9F6FD609C4FB436A23235B7882ED651346E95799C113B; `ICTSweepFocusRenderer.mqh` A2803C682F98B32E74E0BE7DC41810CAEB94D4993129D426614BD5C005CBC2F7; `ICTSmartDashboard.mqh` 22ADF622DE06FBD35B2F1EC83C02E2B7A7526AD6E5BFDD3A7CEE65C2A499FD36; `ICTAnalyticalDashboard.mqh` 3AEAD0DA734C5FB12D050D672F1356E3F4D1F83E0854E4699929E63EF5C7C3C3; `ICTDecisionSupportEA.mq5` F11DE482BA64E9895863F9B5F5F3646CB6477D6CC4E4B003AE0932F95E4642EA. Chưa compile/test, chưa rebuild EX5 hoặc nghiệm thu chart MT5 |

Các lần copy/hash trong lịch sử không xác nhận terminal đang chạy bản nào vào hiện tại. Cần đối chiếu đúng terminal, binary và Inputs tại thời điểm sử dụng.

**Bàn giao tiếp tục 02/12/2026:** hoàn tất tích hợp kiểm tra phần bổ sung 30/11, giữ nguyên bố cục thư mục và đường gọi hiện hữu. Nối fixture PD Array/lịch sử sweep và codec range vào core runner; sửa hai lỗi dữ liệu/kỳ vọng fixture; bổ sung từ chối số nến âm ở decoder. **687/687 core PASS, 30/30 compile sạch**, EX5 workspace đã rebuild. [Manifest kiểm chứng](../Tests/Reports/ICT_CONTINUATION_20261202.json) ghi SHA-256 nguồn/binary/log và preset 303 Inputs. Lần này không chạy Verify toàn bộ, Tester, giao dịch hoặc deploy vào terminal người dùng.

**Bàn giao tiếp tục 04/12/2026:** bổ sung horizon hiển thị #2/#3+ cho range, đo closed-bar spacing native cho pool ngoài sequence, hiển thị khoảng từ #1 trong label/tooltip/focus và đếm #2/#3+ riêng trong dashboard history. 30 log compile `sweep_display_20261204` đều ghi 0 lỗi/0 cảnh báo. Fixture mới được compile nhưng chưa chạy; không có Tester, chart runtime/restart, ảnh MT5, Verify toàn bộ hoặc deploy terminal trong mốc này.

**Bàn giao tiếp tục 09/12/2026:** chạy `Tests/RunICTCoreFixtures.ps1`, bao gồm fixture spacing/native display bổ sung. **718/718 core PASS, 0 failures**; log kết quả tại [ICT_UNIFIED_CORE_FIXTURES.txt](../Tests/Reports/ICT_UNIFIED_CORE_FIXTURES.txt). Đây là thực thi thuật toán qua adapter C#, không phải MT5 runtime. Không chạy Verify toàn bộ, Tester, restart/chart visual, giao dịch hoặc deploy terminal; do đó chưa nâng mức nghiệm thu runtime.

**Bổ sung hiển thị quản trị rủi ro / SSL-BSL:** bảng risk được kế thừa và khởi tạo từ EA nền ở cả DecisionSupport lẫn SmartDecision; Inputs `Show_Position_Risk`, vị trí và kích thước áp dụng cho cả hai. Đường BSL/SSL chưa chạm dùng `Range_Untouched_Level_Width` mặc định 3. Chỉ thay đổi hình thức; không sửa reducer hay điều kiện sinh tín hiệu. Cần compile/copy EX5 vào đúng thư mục MT5 và xác minh chart thực tế; workspace không có bằng chứng terminal đã reload binary.

**Điểm tiếp tục:** nạp đồng bộ hai EA/indicator khi triển khai để cùng dùng range schema 5 và nghiệm thu chart M5/M15/H1: #2/#3 trong cửa sổ 90 nến, HTF chỉ xuất hiện sau reclaim, không chồng lấn nhãn native, cờ tắt dọn object và PD Array/DNN từ chối snapshot cũ. Chụp ảnh/log sau restart và ghi Inputs thực tế trước khi đánh dấu runtime PASS. Các backlog P0 về provenance và daily latch tại phần 12 vẫn còn nguyên.

### 13.4. Quy tắc cập nhật tiếp theo

Mỗi lần cập nhật, sửa **ma trận hiện trạng trước**, sau đó mới thêm một dòng lịch sử. Ghi rõ nguồn, ngày, phạm vi test, source/binary hash liên quan và phần chưa nghiệm thu. Khi đổi default, thay hướng dẫn sử dụng và bảng Inputs tương ứng; không chèn một bullet mới trước tiêu đề hoặc để hai mô tả hiện hành trái nhau.

Tách bốn kết luận: **đã có mã → đã kiểm tra thuật toán/compile → đã chạy đúng trên MT5 → đã có bằng chứng kinh tế ngoài mẫu**. Chỉ nâng mức hoàn thành khi có bằng chứng cho đúng bước đó.
