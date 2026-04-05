import AppKit

private let kColumnWidth: CGFloat = 88
private let kBarWidth:    CGFloat = 28

class SystemMonitorView: NSView {

    private var rows: [MetricRowView] = []

    override init(frame: NSRect) {
        super.init(frame: NSRect(x: 0, y: 0, width: kColumnWidth, height: 30))
    }
    required init?(coder: NSCoder) { fatalError() }

    override var intrinsicContentSize: NSSize {
        let cols = max(1, Int(ceil(Double(rows.count) / 2.0)))
        return NSSize(width: CGFloat(cols) * kColumnWidth, height: 30)
    }

    func update(metrics: [Metric]) {
        rows.forEach { $0.removeFromSuperview() }
        rows.removeAll()

        for metric in metrics {
            let row = MetricRowView(metric: metric)
            addSubview(row)
            rows.append(row)
        }
        layoutRows()
        invalidateIntrinsicContentSize()
    }

    private func layoutRows() {
        let colCount = max(1, Int(ceil(Double(rows.count) / 2.0)))
        let totalWidth = CGFloat(colCount) * kColumnWidth
        frame.size.width = totalWidth

        for (i, row) in rows.enumerated() {
            let col = i / 2
            let isTop = i % 2 == 0
            let x = CGFloat(col) * kColumnWidth
            let y: CGFloat = isTop ? 17 : 4
            row.frame = NSRect(x: x, y: y, width: kColumnWidth, height: 11)
        }
    }
}

// MARK: - Single metric row

class MetricRowView: NSView {

    private let labelView = NSTextField(labelWithString: "")
    private let barBg     = NSView()
    private let barFill   = NSView()
    private let valueView = NSTextField(labelWithString: "")

    init(metric: Metric) {
        super.init(frame: .zero)
        setup()
        apply(metric: metric)
    }
    required init?(coder: NSCoder) { fatalError() }

    private func setup() {
        labelView.font      = .systemFont(ofSize: 9, weight: .semibold)
        labelView.textColor = NSColor.white.withAlphaComponent(0.65)
        labelView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(labelView)

        barBg.wantsLayer = true
        barBg.layer?.cornerRadius = 2
        barBg.layer?.backgroundColor = NSColor.white.withAlphaComponent(0.2).cgColor
        barBg.translatesAutoresizingMaskIntoConstraints = false
        addSubview(barBg)

        barFill.wantsLayer = true
        barFill.layer?.cornerRadius = 2
        barFill.translatesAutoresizingMaskIntoConstraints = false
        barBg.addSubview(barFill)

        valueView.font      = .monospacedDigitSystemFont(ofSize: 9, weight: .regular)
        valueView.textColor = .white
        valueView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(valueView)

        NSLayoutConstraint.activate([
            labelView.centerYAnchor.constraint(equalTo: centerYAnchor),
            labelView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 6),
            labelView.widthAnchor.constraint(equalToConstant: 22),

            barBg.centerYAnchor.constraint(equalTo: centerYAnchor),
            barBg.leadingAnchor.constraint(equalTo: labelView.trailingAnchor, constant: 3),
            barBg.widthAnchor.constraint(equalToConstant: kBarWidth),
            barBg.heightAnchor.constraint(equalToConstant: 4),

            barFill.topAnchor.constraint(equalTo: barBg.topAnchor),
            barFill.bottomAnchor.constraint(equalTo: barBg.bottomAnchor),
            barFill.leadingAnchor.constraint(equalTo: barBg.leadingAnchor),

            valueView.centerYAnchor.constraint(equalTo: centerYAnchor),
            valueView.leadingAnchor.constraint(equalTo: barBg.trailingAnchor, constant: 3),
            valueView.widthAnchor.constraint(equalToConstant: 28),
        ])
    }

    private var fillWidthConstraint: NSLayoutConstraint?

    func apply(metric: Metric) {
        labelView.stringValue = metric.label
        valueView.stringValue = metric.value

        fillWidthConstraint?.isActive = false
        fillWidthConstraint = barFill.widthAnchor.constraint(equalToConstant: CGFloat(min(metric.ratio, 1.0)) * kBarWidth)
        fillWidthConstraint?.isActive = true

        let color: NSColor
        switch metric.ratio {
        case ..<0.6:  color = .systemGreen
        case ..<0.85: color = .systemYellow
        default:      color = .systemRed
        }
        barFill.layer?.backgroundColor = color.cgColor
    }
}
