@php
    $csTheme = $theme ?? 'blue';
    $isEmerald = $csTheme === 'emerald';
@endphp
<style>
    .cs-native-hidden {
        position: absolute !important;
        bottom: 0 !important;
        left: 16px !important;
        width: 1px !important;
        height: 1px !important;
        padding: 0 !important;
        margin: 0 !important;
        overflow: hidden !important;
        clip: rect(0, 0, 0, 0) !important;
        white-space: nowrap !important;
        border: 0 !important;
        opacity: 0 !important;
        pointer-events: none !important;
    }
    .cs-portal-menu {
        position: fixed;
        z-index: 10050;
        background: rgba(255, 255, 255, 0.97);
        backdrop-filter: blur(14px);
        -webkit-backdrop-filter: blur(14px);
        border: 1px solid rgba(226, 232, 240, 0.95);
        border-radius: 0.875rem;
        box-shadow: 0 18px 40px -8px rgba(15, 23, 42, 0.16), 0 4px 12px -2px rgba(15, 23, 42, 0.06);
        transform-origin: top center;
        animation: csMenuIn 0.16s cubic-bezier(0.16, 1, 0.3, 1) forwards;
    }
    .cs-portal-menu.cs-flip-up {
        transform-origin: bottom center;
    }
    @keyframes csMenuIn {
        from { opacity: 0; transform: translateY(-4px) scale(0.98); }
        to   { opacity: 1; transform: translateY(0) scale(1); }
    }
    .cs-options-scroll::-webkit-scrollbar {
        width: 6px;
    }
    .cs-options-scroll::-webkit-scrollbar-thumb {
        background: {{ $isEmerald ? '#10b981' : '#3b82f6' }};
        border-radius: 99px;
    }
</style>

<script>
(function () {
    if (window.__PrakerinCustomSelectLoaded) return;
    window.__PrakerinCustomSelectLoaded = true;

    const THEME = @json($isEmerald ? 'emerald' : 'blue');
    const ACCENT = THEME === 'emerald'
        ? {
            ring: 'ring-2 ring-emerald-500/20 border-emerald-500 bg-white',
            compactHover: 'hover:bg-emerald-50/70',
            optHover: 'hover:bg-emerald-50 hover:text-emerald-700',
            optActive: 'bg-emerald-50/80 text-emerald-700',
            dot: 'bg-emerald-500',
            check: 'text-emerald-600',
            searchFocus: 'focus:border-emerald-500 focus:ring-2 focus:ring-emerald-500/20'
        }
        : {
            ring: 'ring-2 ring-blue-500/20 border-blue-500 bg-white',
            compactHover: 'hover:bg-blue-50/70',
            optHover: 'hover:bg-blue-50 hover:text-blue-600',
            optActive: 'bg-blue-50/80 text-blue-700',
            dot: 'bg-blue-500',
            check: 'text-blue-600',
            searchFocus: 'focus:border-blue-500 focus:ring-2 focus:ring-blue-500/20'
        };

    let activeInstance = null;

    function closeActiveMenu() {
        if (!activeInstance) return;
        const inst = activeInstance;
        activeInstance = null;
        if (inst.menuEl && inst.menuEl.parentNode) {
            inst.menuEl.parentNode.removeChild(inst.menuEl);
        }
        inst.menuEl = null;
        inst.chevron.classList.remove('rotate-180');
        ACCENT.ring.split(' ').forEach(c => inst.trigger.classList.remove(c));
        inst.trigger.setAttribute('aria-expanded', 'false');
    }

    function interceptValueProperty(select, onSync) {
        const proto = HTMLSelectElement.prototype;
        const desc = Object.getOwnPropertyDescriptor(proto, 'value');
        const idxDesc = Object.getOwnPropertyDescriptor(proto, 'selectedIndex');
        if (desc && desc.get && desc.set) {
            Object.defineProperty(select, 'value', {
                configurable: true,
                enumerable: true,
                get: function () { return desc.get.call(this); },
                set: function (v) {
                    desc.set.call(this, v);
                    onSync();
                }
            });
        }
        if (idxDesc && idxDesc.get && idxDesc.set) {
            Object.defineProperty(select, 'selectedIndex', {
                configurable: true,
                enumerable: true,
                get: function () { return idxDesc.get.call(this); },
                set: function (v) {
                    idxDesc.set.call(this, v);
                    onSync();
                }
            });
        }
    }

    function extractWidthClass(cls) {
        if (/\bw-full\b/.test(cls)) return 'w-full';
        const m = cls.match(/\bw-(?:\d+|auto|\[\S+\])\b/);
        return m ? m[0] : '';
    }

    function enhanceSelect(select) {
        if (select.dataset.csEnhanced === '1' || select.multiple || (select.size && select.size > 1)) {
            return;
        }
        if (select.dataset.nativeSelect === 'true') {
            return;
        }
        select.dataset.csEnhanced = '1';

        const origClass = select.className || '';
        const isCompact = /\bbg-transparent\b/.test(origClass) && !/\bborder\b/.test(origClass);
        const extractedWidth = extractWidthClass(origClass);
        const widthCls = isCompact ? 'w-auto' : (extractedWidth || 'w-auto min-w-[12rem]');

        // Hide any old hardcoded sibling SVG arrow inside a relative wrapper
        const parent = select.parentElement;
        if (parent && parent.classList.contains('relative')) {
            Array.from(parent.children).forEach(child => {
                if (child !== select && child.classList.contains('pointer-events-none')) {
                    child.style.display = 'none';
                }
            });
        }

        // Wrapper
        const wrapper = document.createElement('div');
        wrapper.className = `cs-wrapper relative ${isCompact ? 'inline-block' : 'block'} ${widthCls}`;

        // Trigger button
        const trigger = document.createElement('button');
        trigger.type = 'button';
        trigger.setAttribute('aria-haspopup', 'listbox');
        trigger.setAttribute('aria-expanded', 'false');

        if (isCompact) {
            trigger.className = `cs-trigger flex items-center justify-between gap-1.5 px-3 py-1.5 rounded-lg text-xs font-bold text-gray-700 ${ACCENT.compactHover} transition duration-200 cursor-pointer select-none whitespace-nowrap`;
        } else {
            const isSmallText = /\btext-xs\b/.test(origClass);
            const padCls = /\bpy-3\b/.test(origClass) ? 'px-4 py-3' : 'px-3.5 py-2.5';
            trigger.className = `cs-trigger ${widthCls} flex items-center justify-between gap-2 ${padCls} bg-white border border-gray-200 hover:border-gray-300 rounded-xl shadow-[0_1px_2px_rgba(0,0,0,0.03)] ${isSmallText ? 'text-xs' : 'text-sm'} font-semibold text-gray-800 transition duration-200 cursor-pointer text-left select-none`;
        }

        const labelSpan = document.createElement('span');
        labelSpan.className = 'cs-label truncate block flex-1';

        const chevron = document.createElement('span');
        chevron.className = 'cs-chevron shrink-0 text-gray-400 transition-transform duration-200 flex items-center';
        chevron.innerHTML = '<svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2.2" d="M19 9l-7 7-7-7"/></svg>';

        trigger.appendChild(labelSpan);
        trigger.appendChild(chevron);

        // Insert wrapper right before select, keep select inside wrapper so form submission & validation position work
        select.parentNode.insertBefore(wrapper, select);
        wrapper.appendChild(select);
        wrapper.appendChild(trigger);
        select.classList.add('cs-native-hidden');
        select.tabIndex = -1;

        const instance = {
            select,
            wrapper,
            trigger,
            labelSpan,
            chevron,
            isCompact,
            menuEl: null
        };

        function syncTriggerLabel() {
            const opt = select.options[select.selectedIndex];
            const text = opt ? opt.textContent.trim() : 'Pilih...';
            labelSpan.textContent = text;
            const isPlaceholder = opt && opt.value === '' && select.selectedIndex === 0;
            labelSpan.classList.toggle('text-gray-400', Boolean(isPlaceholder));
            labelSpan.classList.toggle('font-normal', Boolean(isPlaceholder));
            trigger.disabled = select.disabled;
            trigger.classList.toggle('opacity-60', select.disabled);
            trigger.classList.toggle('cursor-not-allowed', select.disabled);
        }

        function positionMenu() {
            if (!instance.menuEl) return;
            const rect = trigger.getBoundingClientRect();
            const menu = instance.menuEl;
            const minWidth = Math.max(rect.width, isCompact ? 176 : rect.width);
            menu.style.width = `${Math.min(minWidth, window.innerWidth - 24)}px`;

            const menuHeight = menu.offsetHeight || 240;
            const spaceBelow = window.innerHeight - rect.bottom - 12;
            const spaceAbove = rect.top - 12;
            const flipUp = spaceBelow < Math.min(menuHeight, 220) && spaceAbove > spaceBelow;

            menu.classList.toggle('cs-flip-up', flipUp);

            let left = rect.left;
            const actualWidth = parseFloat(menu.style.width);
            if (left + actualWidth > window.innerWidth - 12) {
                left = Math.max(12, window.innerWidth - actualWidth - 12);
            }
            menu.style.left = `${left}px`;

            if (flipUp) {
                menu.style.top = 'auto';
                menu.style.bottom = `${window.innerHeight - rect.top + 6}px`;
            } else {
                menu.style.bottom = 'auto';
                menu.style.top = `${rect.bottom + 6}px`;
            }
        }

        function openMenu() {
            if (select.disabled) return;
            if (activeInstance === instance) {
                closeActiveMenu();
                return;
            }
            closeActiveMenu();

            const menu = document.createElement('div');
            menu.className = 'cs-portal-menu overflow-hidden';
            menu.setAttribute('role', 'listbox');

            const totalOptions = select.options.length;
            let searchInput = null;

            if (totalOptions > 5 || select.dataset.searchable === 'true') {
                const searchBox = document.createElement('div');
                searchBox.className = 'p-2 border-b border-gray-100 bg-gray-50/70';
                searchBox.innerHTML = `
                    <div class="relative">
                        <svg class="w-3.5 h-3.5 text-gray-400 absolute left-3 top-1/2 -translate-y-1/2 pointer-events-none" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M21 21l-4.35-4.35M17 11a6 6 0 11-12 0 6 6 0 0112 0z"/>
                        </svg>
                        <input type="text" placeholder="Cari pilihan..." class="cs-search w-full pl-8 pr-3 py-1.5 text-xs font-medium bg-white border border-gray-200 rounded-lg outline-none ${ACCENT.searchFocus} transition">
                    </div>
                `;
                menu.appendChild(searchBox);
                searchInput = searchBox.querySelector('.cs-search');
            }

            const listContainer = document.createElement('div');
            listContainer.className = 'cs-options-scroll max-h-60 overflow-y-auto py-1.5';

            function renderItems(filterText) {
                listContainer.innerHTML = '';
                const q = (filterText || '').trim().toLowerCase();
                let renderedCount = 0;

                function createOptionBtn(opt) {
                    if (opt.hidden || (opt.style && opt.style.display === 'none')) return null;
                    const text = opt.textContent.trim();
                    if (q && !text.toLowerCase().includes(q)) return null;

                    renderedCount++;
                    const isSelected = opt.selected;
                    const isPlaceholder = opt.value === '' && opt.index === 0;
                    const btn = document.createElement('button');
                    btn.type = 'button';
                    btn.disabled = opt.disabled;
                    btn.dataset.optIndex = String(opt.index);

                    let cls = 'w-full text-left px-3.5 py-2 text-xs font-semibold transition flex items-center justify-between gap-2 ';
                    if (opt.disabled) {
                        cls += 'text-gray-400 opacity-50 cursor-not-allowed';
                    } else if (isSelected) {
                        cls += `${ACCENT.optActive} font-bold`;
                    } else {
                        cls += `text-gray-700 ${ACCENT.optHover}`;
                    }
                    btn.className = cls;

                    const leftWrap = document.createElement('span');
                    leftWrap.className = 'flex items-center gap-2.5 min-w-0 flex-1';

                    const dot = document.createElement('span');
                    dot.className = `w-1.5 h-1.5 rounded-full shrink-0 ${
                        isPlaceholder || opt.value === 'all'
                            ? 'bg-gray-300'
                            : (isSelected ? ACCENT.dot : 'bg-gray-300')
                    }`;

                    const txt = document.createElement('span');
                    txt.className = 'truncate';
                    txt.textContent = text;

                    leftWrap.appendChild(dot);
                    leftWrap.appendChild(txt);
                    btn.appendChild(leftWrap);

                    if (isSelected) {
                        const check = document.createElement('span');
                        check.className = `shrink-0 ${ACCENT.check}`;
                        check.innerHTML = '<svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2.5" d="M5 13l4 4L19 7"/></svg>';
                        btn.appendChild(check);
                    }

                    btn.addEventListener('click', function (e) {
                        e.preventDefault();
                        e.stopPropagation();
                        if (opt.disabled) return;
                        const changed = select.selectedIndex !== opt.index;
                        select.selectedIndex = opt.index;
                        syncTriggerLabel();
                        closeActiveMenu();
                        if (changed) {
                            select.dispatchEvent(new Event('change', { bubbles: true }));
                        }
                    });

                    return btn;
                }

                Array.from(select.children).forEach(child => {
                    if (child.tagName === 'OPTGROUP') {
                        const groupItems = [];
                        Array.from(child.children).forEach(opt => {
                            if (opt.tagName === 'OPTION') {
                                const btn = createOptionBtn(opt);
                                if (btn) groupItems.push(btn);
                            }
                        });
                        if (groupItems.length > 0) {
                            const hdr = document.createElement('div');
                            hdr.className = 'px-3.5 pt-2 pb-1 text-[10px] font-extrabold uppercase tracking-wider text-gray-400 select-none';
                            hdr.textContent = child.label || '';
                            listContainer.appendChild(hdr);
                            groupItems.forEach(b => listContainer.appendChild(b));
                        }
                    } else if (child.tagName === 'OPTION') {
                        const btn = createOptionBtn(child);
                        if (btn) listContainer.appendChild(btn);
                    }
                });

                if (renderedCount === 0) {
                    const empty = document.createElement('div');
                    empty.className = 'px-4 py-3 text-xs text-gray-400 text-center italic';
                    empty.textContent = 'Pilihan tidak ditemukan';
                    listContainer.appendChild(empty);
                }
            }

            renderItems('');
            menu.appendChild(listContainer);
            document.body.appendChild(menu);

            instance.menuEl = menu;
            activeInstance = instance;
            chevron.classList.add('rotate-180');
            if (!isCompact) {
                ACCENT.ring.split(' ').forEach(c => trigger.classList.add(c));
            }
            trigger.setAttribute('aria-expanded', 'true');

            positionMenu();

            const selectedBtn = listContainer.querySelector(`button[data-opt-index="${select.selectedIndex}"]`);
            if (selectedBtn) {
                selectedBtn.scrollIntoView({ block: 'nearest' });
            }

            if (searchInput) {
                searchInput.addEventListener('input', function () {
                    renderItems(this.value);
                    positionMenu();
                });
                setTimeout(() => searchInput.focus(), 10);
            }
        }

        trigger.addEventListener('click', function (e) {
            e.preventDefault();
            e.stopPropagation();
            openMenu();
        });

        select.addEventListener('change', syncTriggerLabel);
        if (select.form) {
            select.form.addEventListener('reset', function () {
                setTimeout(syncTriggerLabel, 0);
            });
        }

        interceptValueProperty(select, syncTriggerLabel);

        const optObserver = new MutationObserver(syncTriggerLabel);
        optObserver.observe(select, { childList: true, subtree: true, attributes: true });

        syncTriggerLabel();
    }

    function initAllCustomSelects(root) {
        (root || document).querySelectorAll('select').forEach(enhanceSelect);
    }

    document.addEventListener('click', function (e) {
        if (!activeInstance) return;
        if (activeInstance.trigger.contains(e.target)) return;
        if (activeInstance.menuEl && activeInstance.menuEl.contains(e.target)) return;
        closeActiveMenu();
    });

    document.addEventListener('keydown', function (e) {
        if (e.key === 'Escape' && activeInstance) {
            closeActiveMenu();
        }
    });

    window.addEventListener('resize', closeActiveMenu);
    window.addEventListener('scroll', function (e) {
        if (!activeInstance) return;
        if (activeInstance.menuEl && activeInstance.menuEl.contains(e.target)) return;
        closeActiveMenu();
    }, true);

    if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', function () {
            initAllCustomSelects(document);
        });
    } else {
        initAllCustomSelects(document);
    }

    const domObserver = new MutationObserver(function (mutations) {
        mutations.forEach(m => {
            m.addedNodes.forEach(node => {
                if (node.nodeType === 1) {
                    if (node.tagName === 'SELECT') enhanceSelect(node);
                    else if (node.querySelectorAll) initAllCustomSelects(node);
                }
            });
        });
    });

    document.addEventListener('DOMContentLoaded', function () {
        domObserver.observe(document.body, { childList: true, subtree: true });
    });

    window.PrakerinCustomSelect = { refresh: initAllCustomSelects, close: closeActiveMenu };
})();
</script>
