#target premierepro

var CreatorDateClone = CreatorDateClone || {};

CreatorDateClone.quote = function (value) {
    return '"' + String(value).replace(/[\\"\u0000-\u001f]/g, function (character) {
        var escapes = { "\\": "\\\\", '"': '\\"', "\b": "\\b", "\f": "\\f", "\n": "\\n", "\r": "\\r", "\t": "\\t" };
        if (escapes[character]) return escapes[character];
        var hex = character.charCodeAt(0).toString(16);
        return "\\u" + ("0000" + hex).slice(-4);
    }) + '"';
};

CreatorDateClone.stringify = function (value) {
    if (value === null || value === undefined) return "null";
    var type = typeof value, parts = [], index, key;
    if (type === "string") return CreatorDateClone.quote(value);
    if (type === "number") return isFinite(value) ? String(value) : "null";
    if (type === "boolean") return value ? "true" : "false";
    if (value instanceof Array) {
        for (index = 0; index < value.length; index++) parts.push(CreatorDateClone.stringify(value[index]));
        return "[" + parts.join(",") + "]";
    }
    if (type === "object") {
        for (key in value) {
            if (value.hasOwnProperty && !value.hasOwnProperty(key)) continue;
            if (typeof value[key] === "function" || typeof value[key] === "undefined") continue;
            parts.push(CreatorDateClone.quote(key) + ":" + CreatorDateClone.stringify(value[key]));
        }
        return "{" + parts.join(",") + "}";
    }
    return "null";
};

CreatorDateClone.result = function (ok, data, message) {
    return CreatorDateClone.stringify({ ok: ok, data: data || null, message: message || "" });
};

CreatorDateClone.today = function () {
    var date = new Date();
    // Between midnight and 05:59:59, Creator still works on the previous day.
    if (date.getHours() < 6) date.setDate(date.getDate() - 1);
    var month = String(date.getMonth() + 1);
    var day = String(date.getDate());
    if (month.length < 2) month = "0" + month;
    if (day.length < 2) day = "0" + day;
    return month + day;
};

CreatorDateClone.isBin = function (item) {
    return item && (String(item.type) === "BIN" ||
        (typeof ProjectItemType !== "undefined" && item.type === ProjectItemType.BIN));
};

CreatorDateClone.children = function (bin) {
    var result = [];
    if (!bin || !bin.children) return result;
    for (var index = 0; index < bin.children.numItems; index++) result.push(bin.children[index]);
    return result;
};

CreatorDateClone.findParent = function (target, current) {
    current = current || app.project.rootItem;
    var children = CreatorDateClone.children(current);
    for (var index = 0; index < children.length; index++) {
        if (String(children[index].nodeId) === String(target.nodeId)) return current;
        if (CreatorDateClone.isBin(children[index])) {
            var found = CreatorDateClone.findParent(target, children[index]);
            if (found) return found;
        }
    }
    return null;
};

CreatorDateClone.validDateMatch = function (name) {
    return /(?:0[1-9]|1[0-2])(?:0[1-9]|[12][0-9]|3[01])/.exec(String(name));
};

CreatorDateClone.contains = function (array, value) {
    for (var index = 0; index < array.length; index++) if (array[index] === value) return true;
    return false;
};

CreatorDateClone.uniqueName = function (baseName, existingNames, insertionIndex) {
    if (!CreatorDateClone.contains(existingNames, baseName)) return baseName;
    if (insertionIndex === undefined || insertionIndex < 0 || insertionIndex > baseName.length) insertionIndex = baseName.length;
    var prefix = baseName.substring(0, insertionIndex);
    var remainder = baseName.substring(insertionIndex);
    for (var number = 2; number < 100000; number++) {
        var candidate = prefix + "-" + number + remainder;
        if (!CreatorDateClone.contains(existingNames, candidate)) return candidate;
    }
    throw new Error("无法生成可用名称");
};

CreatorDateClone.nextDateVersionName = function (baseName, existingNames, insertionIndex) {
    if (insertionIndex === undefined || insertionIndex < 0 || insertionIndex > baseName.length) {
        insertionIndex = baseName.length;
    }
    var prefix = baseName.substring(0, insertionIndex);
    var suffix = baseName.substring(insertionIndex);
    var versionPrefix = prefix + "-";
    var maximum = 0;
    for (var index = 0; index < existingNames.length; index++) {
        var existing = String(existingNames[index]);
        if (existing === baseName) {
            if (maximum < 1) maximum = 1;
            continue;
        }
        if (existing.indexOf(versionPrefix) !== 0) continue;
        var numberEnd = existing.length - suffix.length;
        if (numberEnd <= versionPrefix.length) continue;
        if (suffix && existing.substring(numberEnd) !== suffix) continue;
        var numberText = existing.substring(versionPrefix.length, numberEnd);
        if (!/^\d+$/.test(numberText)) continue;
        var version = Number(numberText);
        if (version >= 2 && version > maximum) maximum = version;
    }
    if (maximum === 0) return baseName;
    return prefix + "-" + String(maximum + 1) + suffix;
};

CreatorDateClone.updatedNameInfo = function (name, targetDate) {
    name = String(name);
    var match = CreatorDateClone.validDateMatch(name);
    if (!match) return null;
    var dateIndex = match.index;
    var remainder = name.substring(dateIndex + 4);
    var versionMatch = /^(?:-\d+)+/.exec(remainder);
    if (versionMatch) {
        var afterVersion = remainder.substring(versionMatch[0].length);
        // Remove only a real version token. Keep text such as “-2机位” intact.
        if (afterVersion === "" || /^[\s_]/.test(afterVersion)) remainder = afterVersion;
    }
    return {
        name: name.substring(0, dateIndex) + (targetDate || CreatorDateClone.today()) + remainder,
        insertionIndex: dateIndex + 4
    };
};

CreatorDateClone.childNames = function (bin) {
    var children = CreatorDateClone.children(bin), names = [];
    for (var index = 0; index < children.length; index++) names.push(String(children[index].name));
    return names;
};

CreatorDateClone.sequenceForProjectItem = function (projectItem) {
    if (!projectItem || !app.project || !app.project.sequences) return null;
    for (var index = 0; index < app.project.sequences.numSequences; index++) {
        var sequence = app.project.sequences[index];
        if (sequence.projectItem && String(sequence.projectItem.nodeId) === String(projectItem.nodeId)) return sequence;
    }
    return null;
};

CreatorDateClone.directSequences = function (bin) {
    var children = CreatorDateClone.children(bin), sequences = [];
    for (var index = 0; index < children.length; index++) {
        var item = children[index];
        if (CreatorDateClone.isBin(item)) continue;
        var sequence = CreatorDateClone.sequenceForProjectItem(item);
        if (sequence) sequences.push(sequence);
    }
    return sequences;
};

CreatorDateClone.sequenceNamesInSiblingBinSeries = function (parent, binBaseName, targetDate) {
    var names = [];
    var siblings = CreatorDateClone.children(parent);
    for (var siblingIndex = 0; siblingIndex < siblings.length; siblingIndex++) {
        var sibling = siblings[siblingIndex];
        if (!CreatorDateClone.isBin(sibling)) continue;
        var siblingInfo = CreatorDateClone.updatedNameInfo(sibling.name, targetDate);
        if (!siblingInfo || siblingInfo.name !== binBaseName) continue;
        var sequences = CreatorDateClone.directSequences(sibling);
        for (var sequenceIndex = 0; sequenceIndex < sequences.length; sequenceIndex++) {
            names.push(String(sequences[sequenceIndex].name));
        }
    }
    return names;
};

CreatorDateClone.sequenceIDs = function () {
    var ids = {};
    for (var index = 0; index < app.project.sequences.numSequences; index++) {
        ids[String(app.project.sequences[index].sequenceID)] = true;
    }
    return ids;
};

CreatorDateClone.cloneSequence = function (source) {
    var before = CreatorDateClone.sequenceIDs();
    var cloneResult = source.clone();
    if (!cloneResult) throw new Error("无法克隆序列：“" + source.name + "”");
    // Newer Premiere builds can return the cloned Sequence directly.
    if (typeof cloneResult === "object" && cloneResult.projectItem) return cloneResult;
    for (var index = 0; index < app.project.sequences.numSequences; index++) {
        var candidate = app.project.sequences[index];
        if (!before[String(candidate.sequenceID)]) return candidate;
    }
    throw new Error("序列已克隆，但无法定位新序列：“" + source.name + "”");
};

CreatorDateClone.sameProjectItem = function (left, right) {
    return left && right && String(left.nodeId) === String(right.nodeId);
};

CreatorDateClone.moveIntoBin = function (projectItem, destinationBin) {
    if (!projectItem || !destinationBin) return false;
    for (var attempt = 0; attempt < 3; attempt++) {
        projectItem.moveBin(destinationBin);
        // Premiere can update the project tree shortly after moveBin returns.
        if (typeof $ !== "undefined" && $.sleep) $.sleep(60);
        var actualParent = CreatorDateClone.findParent(projectItem);
        if (CreatorDateClone.sameProjectItem(actualParent, destinationBin)) return true;
    }
    return false;
};

CreatorDateClone.selectedSequences = function () {
    var selection = app.getCurrentProjectViewSelection();
    if (!selection || !selection.length) throw new Error("请在项目面板中选择序列");
    var sequences = [];
    for (var index = 0; index < selection.length; index++) {
        var sequence = CreatorDateClone.sequenceForProjectItem(selection[index]);
        if (!sequence) throw new Error("所选项目中包含非序列项目，请只选择序列");
        sequences.push(sequence);
    }
    return sequences;
};

// Sun collection uses only read-only project APIs. The CEP side copies bytes;
// no saveAs, relink, import, timeline edit, or active-sequence fallback here.
CreatorDateClone.collectSelection = function () {
    try {
        var selection = app.project && app.getCurrentProjectViewSelection();
        if (!selection || !selection.length) throw new Error("请先在项目面板选中素材或素材箱。");
        var files = [], seen = {}, skipped = 0;
        function walk(item) {
            if (!item) throw new Error("无法读取依赖素材；请改用项目管理器。");
            var key = "$" + item.nodeId;
            if (item.nodeId !== undefined && item.nodeId !== null) {
                if (seen[key]) return;
                seen[key] = true;
            }
            var i;
            if (CreatorDateClone.isBin(item)) {
                for (i = 0; i < item.children.numItems; i++) walk(item.children[i]);
                return;
            }
            if ((item.isMergedClip && item.isMergedClip()) || (item.isMulticamClip && item.isMulticamClip()))
                throw new Error("合并／多机位素材请用项目管理器打包：" + item.name);
            if (item.isSequence && item.isSequence()) {
                skipped++;
                return;
            }
            var path = item.getMediaPath && item.getMediaPath();
            if (!path || (item.isOffline && item.isOffline()))
                throw new Error("无可用原文件（离线或工程内生成）：" + item.name);
            path = String(path);
            var still = false;
            if (/\d\.(?:png|jpe?g|tiff?|bmp|gif|dpx|exr|tga|cin|psd|dng|heic|webp|jp2)$/i.test(path)) {
                // A numbered photo can also be the first frame of a sequence.
                // Only positively identified single stills are safe to copy alone.
                var meta = item.getProjectMetadata ? String(item.getProjectMetadata()) : "";
                still = /:Column\.Intrinsic\.MediaType(?:\s*=\s*["']\s*(?:Still Image|静止图像|靜止影像)\s*["']|\s*>\s*(?:Still Image|静止图像|靜止影像)\s*<)/i.test(meta);
            }
            files.push({path: path, still: still});
        }
        for (var n = 0; n < selection.length; n++) walk(selection[n]);
        if (!files.length) throw new Error("选区内没有可收集的媒体文件。");
        return CreatorDateClone.result(true, {files: files, skippedSequences: skipped, label: selection.length === 1 ? String(selection[0].name) : "Selection"});
    } catch (e) { return CreatorDateClone.result(false, null, e.message || String(e)); }
};

CreatorDateClone.pickCollectionFolder = function () {
    try {
        var folder = Folder.selectDialog("选择打包存放位置（可新建文件夹）");
        return CreatorDateClone.result(true, folder ? folder.fsName : null);
    } catch (e) { return CreatorDateClone.result(false, null, e.message || String(e)); }
};

CreatorDateClone.durationFrameCount = function (sequence) {
    var frameTicks = Number(sequence.timebase);
    if (!isFinite(frameTicks) || frameTicks <= 0) throw new Error("无法读取序列帧率：“" + sequence.name + "”");

    var inSeconds = Number(sequence.getInPoint());
    var outSeconds = Number(sequence.getOutPoint());
    var hasInOut = isFinite(inSeconds) && isFinite(outSeconds) &&
                   inSeconds >= 0 && outSeconds > inSeconds;
    var durationTicks;
    if (hasInOut) {
        var inTime = sequence.getInPointAsTime();
        var outTime = sequence.getOutPointAsTime();
        durationTicks = Number(outTime.ticks) - Number(inTime.ticks);
    } else {
        durationTicks = Number(sequence.end);
    }
    if (!isFinite(durationTicks) || durationTicks <= 0) {
        throw new Error("序列没有可计算的时长：“" + sequence.name + "”");
    }
    return {
        frames: Math.max(1, Math.round(durationTicks / frameTicks)),
        frameTicks: frameTicks,
        source: hasInOut ? "inOut" : "sequence"
    };
};

CreatorDateClone.durationParts = function (sequence, durationInfo) {
    var durationTime = new Time();
    durationTime.seconds = (durationInfo.frames * durationInfo.frameTicks) / 254016000000;
    try {
        var settings = sequence.getSettings();
        var formatted = durationTime.getFormatted(settings.videoFrameRate, sequence.videoDisplayFormat);
        var match = /^(\d+):(\d{2}):(\d{2})[:;](\d+)$/.exec(String(formatted));
        if (match) {
            return {
                seconds: Number(match[1]) * 3600 + Number(match[2]) * 60 + Number(match[3]),
                frames: Number(match[4])
            };
        }
    } catch (error) {
        // Fall back to frame arithmetic for non-timecode display modes.
    }
    var nominalFPS = Math.max(1, Math.round(254016000000 / durationInfo.frameTicks));
    return {
        seconds: Math.floor(durationInfo.frames / nominalFPS),
        frames: durationInfo.frames % nominalFPS
    };
};

CreatorDateClone.durationLabel = function (parts) {
    var label;
    var secondsText = parts.seconds % 60 < 10 ? "0" + String(parts.seconds % 60) : String(parts.seconds % 60);
    if (parts.seconds < 60) {
        label = String(parts.seconds) + "s";
    } else {
        label = String(Math.floor(parts.seconds / 60)) + "m" + secondsText + "s";
    }
    if (parts.frames > 0) {
        label += (parts.frames < 10 ? "0" : "") + String(parts.frames) + "f";
    }
    return label;
};

CreatorDateClone.nameWithDuration = function (name, durationLabel) {
    name = String(name);
    var durationPattern = /(^|[\s_-])((?:\d+m)?\d+s(?:\d+f)?)([\s_-]|$)/;
    var durationMatch = durationPattern.exec(name);
    if (durationMatch) {
        var tokenIndex = durationMatch.index + durationMatch[1].length;
        return name.substring(0, tokenIndex) + durationLabel +
               name.substring(tokenIndex + durationMatch[2].length);
    }

    // If no duration token exists, place it immediately before the MMDD token.
    var dateMatch = CreatorDateClone.validDateMatch(name);
    if (dateMatch) {
        var insertionIndex = dateMatch.index;
        if (insertionIndex > 0 && /[_-]/.test(name.charAt(insertionIndex - 1))) insertionIndex--;
        var prefix = name.substring(0, insertionIndex);
        var suffix = name.substring(insertionIndex);
        var leadingSeparator = prefix && !/[\s_-]$/.test(prefix) ? " " : "";
        var trailingSeparator = suffix && !/^[\s_-]/.test(suffix) ? "_" : "";
        return prefix + leadingSeparator + durationLabel + trailingSeparator + suffix;
    }
    return name + (name ? " " : "") + durationLabel;
};

CreatorDateClone.updateDurationNames = function () {
    try {
        if (!app.project) throw new Error("请先打开 Premiere 项目");
        var sequences = CreatorDateClone.selectedSequences();
        var changes = [];
        for (var index = 0; index < sequences.length; index++) {
            var sequence = sequences[index];
            var durationInfo = CreatorDateClone.durationFrameCount(sequence);
            var parts = CreatorDateClone.durationParts(sequence, durationInfo);
            var label = CreatorDateClone.durationLabel(parts);
            changes.push({
                sequence: sequence,
                name: CreatorDateClone.nameWithDuration(sequence.name, label),
                label: label,
                source: durationInfo.source
            });
        }

        var updated = [];
        for (var changeIndex = 0; changeIndex < changes.length; changeIndex++) {
            var change = changes[changeIndex];
            change.sequence.name = change.name;
            if (change.sequence.projectItem) change.sequence.projectItem.name = change.name;
            updated.push({ name: change.name, duration: change.label, source: change.source });
        }
        return CreatorDateClone.result(true, {
            sequenceCount: updated.length,
            sequences: updated
        }, "完成");
    } catch (error) {
        return CreatorDateClone.result(false, null, error.message || String(error));
    }
};

CreatorDateClone.run = function () {
    try {
        if (!app.project) throw new Error("请先打开 Premiere 项目");
        var selection = app.getCurrentProjectViewSelection();
        if (!selection || selection.length !== 1 || !CreatorDateClone.isBin(selection[0])) {
            throw new Error("请在项目面板中只选择一个素材箱");
        }

        var targetDate = CreatorDateClone.today();
        var sourceBin = selection[0];
        var binInfo = CreatorDateClone.updatedNameInfo(sourceBin.name, targetDate);
        if (!binInfo) throw new Error("所选素材箱名称中没有有效的 MMDD 日期");
        var parent = CreatorDateClone.findParent(sourceBin);
        if (!parent) throw new Error("无法确定所选素材箱的同级位置");

        var newBinName = CreatorDateClone.uniqueName(binInfo.name,
                                                      CreatorDateClone.childNames(parent),
                                                      binInfo.insertionIndex);
        var newBin = parent.createBin(newBinName);
        if (!newBin) throw new Error("无法创建更新日期的素材箱");
        if (typeof $ !== "undefined" && $.sleep) $.sleep(60);

        var sources = CreatorDateClone.directSequences(sourceBin);
        // Only the matching bin family under this same parent participates in
        // sequence versioning. Unrelated and higher-level bins stay isolated.
        var usedNames = CreatorDateClone.sequenceNamesInSiblingBinSeries(parent,
                                                                          binInfo.name,
                                                                          targetDate);
        var clonedNames = [];
        for (var index = 0; index < sources.length; index++) {
            var source = sources[index];
            var sequenceInfo = CreatorDateClone.updatedNameInfo(source.name, targetDate);
            var baseName = sequenceInfo ? sequenceInfo.name : String(source.name);
            var insertionIndex = sequenceInfo ? sequenceInfo.insertionIndex : baseName.length;
            var cloneName = CreatorDateClone.nextDateVersionName(baseName, usedNames, insertionIndex);
            var clone = CreatorDateClone.cloneSequence(source);
            clone.name = cloneName;
            if (clone.projectItem) clone.projectItem.name = cloneName;
            if (!clone.projectItem || !CreatorDateClone.moveIntoBin(clone.projectItem, newBin)) {
                throw new Error("序列已克隆，但无法移入新素材箱：“" + cloneName + "”");
            }
            usedNames.push(cloneName);
            clonedNames.push(cloneName);
        }

        return CreatorDateClone.result(true, {
            binName: newBinName,
            sequenceCount: clonedNames.length,
            sequenceNames: clonedNames
        }, "完成");
    } catch (error) {
        return CreatorDateClone.result(false, null, error.message || String(error));
    }
};
