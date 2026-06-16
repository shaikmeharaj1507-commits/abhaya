document.addEventListener('DOMContentLoaded', () => {

    // --- Tab Switching Logic ---
    const tabButtons = document.querySelectorAll('.tab-btn');
    const tabPanes = document.querySelectorAll('.tab-pane');

    tabButtons.forEach(btn => {
        btn.addEventListener('click', () => {
            const targetTab = btn.getAttribute('data-tab');

            // Remove active classes
            tabButtons.forEach(tBtn => tBtn.classList.remove('active'));
            tabPanes.forEach(pane => pane.classList.remove('active'));

            // Add active classes
            btn.classList.add('active');
            const targetPane = document.getElementById(targetTab);
            if (targetPane) {
                targetPane.classList.add('active');
            }

            // If brief tab selected, auto-load it
            if (targetTab === 'fileviewer') {
                loadBriefFile();
            }
        });
    });

    // --- Smooth Scroll For Action Buttons ---
    const scrollToNavBtn = document.querySelector('.scroll-to-nav');
    if (scrollToNavBtn) {
        scrollToNavBtn.addEventListener('click', () => {
            document.getElementById('interactive-brief').scrollIntoView({ behavior: 'smooth' });
        });
    }

    // --- Interactive Coordinates Simulator ---
    const coordsValueElement = document.getElementById('mock-coords');
    let lat = 28.6282;
    let lng = 77.3708;
    setInterval(() => {
        // Random drift to coordinates to simulate actual active walking GPS tracking
        lat += (Math.random() - 0.5) * 0.0003;
        lng += (Math.random() - 0.5) * 0.0003;
        if (coordsValueElement) {
            coordsValueElement.textContent = `${lat.toFixed(5)}° N, ${lng.toFixed(5)}° E`;
        }
    }, 3000);

    // --- Technical Architecture Flowchart Data & Interaction ---
    const flowchartSteps = document.querySelectorAll('.flowchart-step');
    const archDetailTitle = document.getElementById('arch-detail-title');
    const archDetailDesc = document.getElementById('arch-detail-desc');
    const archCodeBlock = document.getElementById('arch-code-block');
    const codeTitle = document.getElementById('code-title');

    const architectureData = {
        trigger: {
            title: "SOS Trigger Pipeline",
            desc: "When a threat is detected, the device launches the safety module. The local storage database (SQLCipher) loads encrypted keys and begins local background recording instantly, sending the initial SOS payload.",
            lang: "Kotlin (Android Bridge)",
            code: `// Listening to power button key event pattern in background service
override fun onKeyEvent(event: KeyEvent): Boolean {
    if (event.keyCode == KeyEvent.KEYCODE_POWER) {
        powerPressCount++
        if (powerPressCount >= 3) {
            triggerSystemSOS()
        }
    }
    return super.onKeyEvent(event)
}`
        },
        gateway: {
            title: "WebSocket & API Gateway Routing",
            desc: "The client establishes a secure WebSocket connection over TLS 1.3 to push coordinates. If coordinates cannot be pushed due to offline packet drop, it falls back to cellular telemetry.",
            lang: "Node.js (API Gateway)",
            code: `// Handle real-time WebSocket connections for SOS streaming
io.on('connection', (socket) => {
    socket.on('emergency_sos_start', (data) => {
        socket.join(\`sos_\${data.userId}\`);
        console.log(\`SOS initiated for user: \${data.userId}\`);
        redisClient.publish('sos_alerts', JSON.stringify(data));
    });
});`
        },
        redis: {
            title: "Redis In-Memory Coordinate Dispatcher",
            desc: "Redis Pub/Sub propagates location telemetry instantly to all active guardian nodes and state dispatch centers matching the emergency channel subscriptions.",
            lang: "Golang (Redis Hub)",
            code: `// Subscribe to redis channels for active alert streaming
pubsub := redisClient.Subscribe(ctx, "sos_alerts")
ch := pubsub.Channel()
for msg := range ch {
    var alert AlertPayload
    json.Unmarshal([]byte(msg.Payload), &alert)
    // Route to active WebSocket rooms & emergency control desks
    go routeAlertToGuardians(alert)
}`
        },
        notification: {
            title: "Auto-Answer & CallKit Trigger",
            desc: "Receives silent VoIP push notification to wake the receiver device, initiating the CallKit interface. The phone auto-answers the call using default telephony or accessibility parameters.",
            lang: "Swift (iOS Bridge)",
            code: `// Configure local audio session for silent ambient listening
func setupAudioSession() {
    let session = AVAudioSession.sharedInstance()
    try? session.setCategory(.playAndRecord, mode: .voiceChat, options: [.defaultToSpeaker, .allowBluetooth])
    try? session.setActive(true)
}`
        }
    };

    flowchartSteps.forEach(step => {
        step.addEventListener('click', () => {
            flowchartSteps.forEach(s => s.classList.remove('active'));
            step.classList.add('active');

            const stepKey = step.getAttribute('data-step');
            const data = architectureData[stepKey];

            if (data) {
                archDetailTitle.textContent = data.title;
                archDetailDesc.textContent = data.desc;
                archCodeBlock.textContent = data.code;
                codeTitle.textContent = data.lang;
            }
        });
    });

    // --- Government Compliance Timeline Data & Interaction ---
    const timelineTabs = document.querySelectorAll('.timeline-tab-btn');
    const compBadge = document.getElementById('comp-badge');
    const compTitle = document.getElementById('comp-title');
    const compDesc = document.getElementById('comp-desc');
    const compChecklist = document.getElementById('comp-checklist');

    const complianceData = {
        audit: {
            badge: "Phase 1 Audit",
            title: "Standardization Testing and Quality Certification (STQC)",
            desc: "Before connecting with local and national government policing hubs, the mobile application binaries and core server logic must undergo vulnerability assessments and penetration testing (VAPT) via CERT-In-empanelled labs.",
            checklist: [
                "OWASP Mobile Top 10 security compliance certificate.",
                "End-to-end TLS 1.3 encryption implementation verification.",
                "Zero root/jailbreak vulnerability fallback mechanisms."
            ]
        },
        erss: {
            badge: "Phase 2 Integration",
            title: "ERSS (112 India) Emergency System",
            desc: "Integration with India's central emergency response platform. Standardized CAD (Computer-Aided Dispatch) links are established via CAP xml schemas to deliver live SOS telemetry directly into police dispatcher monitors.",
            checklist: [
                "Common Alerting Protocol (CAP v1.2) XML formatting.",
                "Static IP white-listing with police VPN tunnels.",
                "Secondary backup triggers via direct SMS endpoints."
            ]
        },
        dpdp: {
            badge: "Phase 3 Compliance",
            title: "DPDP Act (India) & Data Sovereignty",
            desc: "Rigorous alignment with the Digital Personal Data Protection Act of India. User data must be stored locally on server centers in India. SOS recording tracks are locked behind cryptographic keys and automatically wiped post-investigation.",
            checklist: [
                "Explicit double opt-in permissions for location telemetry.",
                "Strict local database storage (no cross-border transmission).",
                "Automated 30-day storage wipe protocols for closed emergencies."
            ]
        },
        playstore: {
            badge: "Phase 4 App Store",
            title: "Store Policy Role Clearances",
            desc: "Google Play Store and Apple App Store review cycles. Specifically verifying permissions for CALL_PHONE, ANSWER_PHONE_CALLS, BIND_INCALL_SERVICE, and PushKit VoIP background processing exemptions.",
            checklist: [
                "Google Play 'Default Dialer' role declaration justification.",
                "Apple App Store Critical Alert notifications entitlement.",
                "Video demonstration of the emergency override workflow."
            ]
        }
    };

    timelineTabs.forEach(tab => {
        tab.addEventListener('click', () => {
            timelineTabs.forEach(t => t.classList.remove('active'));
            tab.classList.add('active');

            const key = tab.getAttribute('data-timeline');
            const data = complianceData[key];

            if (data) {
                compBadge.textContent = data.badge;
                compTitle.textContent = data.title;
                compDesc.textContent = data.desc;

                // Clear and recreate checklist items
                compChecklist.innerHTML = '';
                data.checklist.forEach(item => {
                    const li = document.createElement('li');
                    li.textContent = item;
                    compChecklist.appendChild(li);
                });
            }
        });
    });

    // --- Revenue Estimator Calculator Logic ---
    const rangeB2C = document.getElementById('range-b2c');
    const rangeConv = document.getElementById('range-conv');
    const rangeB2B = document.getElementById('range-b2b');
    const rangeSmart = document.getElementById('range-smart');

    const valB2C = document.getElementById('val-b2c');
    const valConv = document.getElementById('val-conv');
    const valB2B = document.getElementById('val-b2b');
    const valSmart = document.getElementById('val-smart');

    const calcMRR = document.getElementById('calc-mrr');
    const calcARR = document.getElementById('calc-arr');
    const breakdownB2C = document.getElementById('breakdown-b2c');
    const breakdownB2B = document.getElementById('breakdown-b2b');
    const breakdownB2G = document.getElementById('breakdown-b2g');

    function formatCurrency(num) {
        return '₹' + Math.round(num).toLocaleString('en-IN');
    }

    function calculateRevenue() {
        const b2cCount = parseInt(rangeB2C.value);
        const convRate = parseFloat(rangeConv.value);
        const b2bSeats = parseInt(rangeB2B.value);
        const smartCities = parseInt(rangeSmart.value);

        // Update Slider Text Displays
        valB2C.textContent = b2cCount.toLocaleString('en-IN');
        valConv.textContent = convRate.toFixed(1) + '%';
        valB2B.textContent = b2bSeats.toLocaleString('en-IN');
        valSmart.textContent = smartCities.toString();

        // Financial Math
        const b2cPremiumUsers = b2cCount * (convRate / 100);
        const b2cMonthlyRev = b2cPremiumUsers * 149; // ₹149 per premium user / month
        const b2bMonthlyRev = b2bSeats * 35; // ₹35 per seat / month
        const b2gMonthlyRev = smartCities * 209000; // ₹209,000 licensing per city / month

        const totalMRR = b2cMonthlyRev + b2bMonthlyRev + b2gMonthlyRev;
        const totalARR = totalMRR * 12;

        // Render Results
        calcMRR.textContent = formatCurrency(totalMRR);
        calcARR.textContent = formatCurrency(totalARR);

        breakdownB2C.textContent = formatCurrency(b2cMonthlyRev) + '/mo';
        breakdownB2B.textContent = formatCurrency(b2bMonthlyRev) + '/mo';
        breakdownB2G.textContent = formatCurrency(b2gMonthlyRev) + '/mo';
    }

    // Bind event listeners to sliders
    [rangeB2C, rangeConv, rangeB2B, rangeSmart].forEach(slider => {
        slider.addEventListener('input', calculateRevenue);
    });

    // Run initial calculation
    calculateRevenue();

    // --- Markdown Parser & Loader ---
    const briefContainer = document.getElementById('brief-md-content');
    const loadBriefBtn = document.getElementById('load-brief-btn');
    let briefCached = null;

    if (loadBriefBtn) {
        loadBriefBtn.addEventListener('click', () => {
            briefCached = null;
            loadBriefFile();
        });
    }

    function loadBriefFile() {
        if (briefCached) {
            briefContainer.innerHTML = briefCached;
            return;
        }

        briefContainer.innerHTML = '<p class="loading-text">Loading brief file content...</p>';

        fetch('abhaya_brief.md')
            .then(response => {
                if (!response.ok) {
                    throw new Error('Brief file not found');
                }
                return response.text();
            })
            .then(markdown => {
                const html = parseSimpleMarkdown(markdown);
                briefCached = html;
                briefContainer.innerHTML = html;
            })
            .catch(err => {
                briefContainer.innerHTML = `<p class="loading-text" style="color: var(--accent-red)">Error loading brief file: ${err.message}</p>`;
            });
    }

    // Simple markdown parser to avoid massive third-party package dependencies
    function parseSimpleMarkdown(md) {
        let lines = md.split('\n');
        let html = '';
        let inList = false;
        let inTable = false;
        let inCode = false;
        let codeBlockContent = '';

        lines.forEach(line => {
            // Trim for checking block changes
            let trimmed = line.trim();

            // Code blocks
            if (trimmed.startsWith('```')) {
                if (inCode) {
                    inCode = false;
                    html += `<pre><code>${escapeHTML(codeBlockContent)}</code></pre>`;
                    codeBlockContent = '';
                } else {
                    inCode = true;
                }
                return;
            }

            if (inCode) {
                codeBlockContent += line + '\n';
                return;
            }

            // Headers
            if (trimmed.startsWith('# ')) {
                closeList();
                closeTable();
                html += `<h1>${parseInline(trimmed.substring(2))}</h1>`;
            } else if (trimmed.startsWith('## ')) {
                closeList();
                closeTable();
                html += `<h2>${parseInline(trimmed.substring(3))}</h2>`;
            } else if (trimmed.startsWith('### ')) {
                closeList();
                closeTable();
                html += `<h3>${parseInline(trimmed.substring(4))}</h3>`;
            } else if (trimmed.startsWith('#### ')) {
                closeList();
                closeTable();
                html += `<h4>${parseInline(trimmed.substring(5))}</h4>`;
            }
            // Horizontal rule
            else if (trimmed === '---') {
                closeList();
                closeTable();
                html += `<hr style="border: 0; border-top: 1px solid var(--border-color); margin: 30px 0;">`;
            }
            // Bullet Lists
            else if (trimmed.startsWith('* ') || trimmed.startsWith('- ') || trimmed.startsWith('• ')) {
                closeTable();
                if (!inList) {
                    html += '<ul style="margin-left: 20px; margin-bottom: 15px; display: flex; flex-direction: column; gap: 6px;">';
                    inList = true;
                }
                // Extract list item content
                let content = trimmed.substring(2);
                html += `<li>${parseInline(content)}</li>`;
            }
            // Table
            else if (trimmed.startsWith('|')) {
                closeList();
                if (!inTable) {
                    html += '<table>';
                    inTable = true;
                }
                
                // Skip separator rows
                if (trimmed.includes('---')) {
                    return;
                }

                let cells = trimmed.split('|').map(c => c.trim()).filter((c, idx, arr) => idx > 0 && idx < arr.length - 1);
                html += '<tr>';
                cells.forEach(cell => {
                    // Decide if th or td
                    if (html.includes('<th>') || html.includes('</td>')) {
                        html += `<td>${parseInline(cell)}</td>`;
                    } else {
                        html += `<th>${parseInline(cell)}</th>`;
                    }
                });
                html += '</tr>';
            }
            // Blank lines
            else if (trimmed === '') {
                closeList();
                closeTable();
            }
            // Paragraphs
            else {
                closeList();
                closeTable();
                html += `<p>${parseInline(line)}</p>`;
            }
        });

        // Cleanup
        closeList();
        closeTable();

        function closeList() {
            if (inList) {
                html += '</ul>';
                inList = false;
            }
        }

        function closeTable() {
            if (inTable) {
                html += '</table>';
                inTable = false;
            }
        }

        function parseInline(text) {
            // Strong: **bold**
            text = text.replace(/\*\*(.*?)\*\*/g, '<strong>$1</strong>');
            // Code: `code`
            text = text.replace(/`(.*?)`/g, '<code style="background: rgba(255,255,255,0.06); padding: 2px 6px; border-radius: 4px; font-family: var(--font-mono); font-size: 0.9em; color: var(--accent-cyan);">$1</code>');
            // Link: [label](url)
            text = text.replace(/\[(.*?)\]\((.*?)\)/g, '<a href="$2" target="_blank" style="color: var(--accent-cyan); text-decoration: none;">$1</a>');
            return text;
        }

        function escapeHTML(str) {
            return str
                .replace(/&/g, '&amp;')
                .replace(/</g, '&lt;')
                .replace(/>/g, '&gt;')
                .replace(/"/g, '&quot;')
                .replace(/'/g, '&#039;');
        }

        return html;
    }

});
