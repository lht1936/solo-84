import Foundation
import NaturalLanguage

class NLPService {
    func extractKeywords(from text: String, maxCount: Int = 10) -> [String] {
        guard !text.isEmpty else { return [] }
        
        let tagger = NLTagger(tagSchemes: [.nameType])
        tagger.string = text
        
        let range = text.startIndex..<text.endIndex
        let options: NLTagger.Options = [.omitWhitespace, .omitPunctuation, .joinNames]
        let tags: [NLTag] = [.personalName, .placeName, .organizationName]
        
        var keywords: Set<String> = []
        
        tagger.enumerateTags(in: range, unit: .word, scheme: .nameType, options: options) { tag, tokenRange in
            if let tag = tag, tags.contains(tag) {
                let keyword = String(text[tokenRange]).trimmingCharacters(in: .whitespacesAndNewlines)
                if keyword.count > 1 {
                    keywords.insert(keyword)
                }
            }
            return true
        }
        
        let linguisticTagger = NLTagger(tagSchemes: [.lemma])
        linguisticTagger.string = text
        
        var wordFrequencies: [String: Int] = [:]
        let stopWords: Set<String> = ["的", "是", "在", "我", "有", "和", "就", "不", "人", "都", "一", "一个", "上", "也", "很", "到", "说", "要", "去", "你", "会", "着", "没有", "看", "好", "自己", "这", "那", "他", "她", "它", "我们", "你们", "他们", "它们", "这个", "那个", "什么", "怎么", "为什么", "哪里", "什么时候", "今天", "明天", "昨天", "现在", "可以", "需要", "应该", "能够", "必须", "因为", "所以", "但是", "然而", "如果", "那么", "虽然", "但是", "而且", "并且", "或者", "还是", "不是", "而是", "等等", "一下"]
        
        linguisticTagger.enumerateTags(in: range, unit: .word, scheme: .lemma, options: options) { tag, tokenRange in
            let word = String(text[tokenRange]).lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            if word.count > 1 && !stopWords.contains(word) {
                wordFrequencies[word, default: 0] += 1
            }
            return true
        }
        
        let frequentWords = wordFrequencies
            .sorted { $0.value > $1.value }
            .prefix(maxCount)
            .map { $0.key }
        
        keywords.formUnion(frequentWords)
        
        return Array(keywords).prefix(maxCount).map { String($0) }
    }
    
    func extractTodoItems(from text: String) -> [TodoItem] {
        guard !text.isEmpty else { return [] }
        
        var todoItems: [TodoItem] = []
        let sentences = splitIntoSentences(text)
        
        let todoPatterns = [
            "需要.*完成",
            "需要.*做",
            "要.*完成",
            "要.*做",
            "应该.*",
            "必须.*",
            "负责.*",
            "请.*",
            ".*需要",
            ".*要做",
            "待办",
            "任务",
            "截止",
            "完成.*"
        ]
        
        for sentence in sentences {
            let trimmedSentence = sentence.trimmingCharacters(in: .whitespacesAndNewlines)
            
            for pattern in todoPatterns {
                if trimmedSentence.range(of: pattern, options: .regularExpression) != nil {
                    let assignee = extractAssignee(from: trimmedSentence)
                    let deadline = extractDeadline(from: trimmedSentence)
                    
                    let content = cleanTodoContent(trimmedSentence)
                    if !content.isEmpty {
                        let todoItem = TodoItem(content: content, assignee: assignee, deadline: deadline)
                        todoItems.append(todoItem)
                        break
                    }
                }
            }
        }
        
        return todoItems
    }
    
    private func splitIntoSentences(_ text: String) -> [String] {
        var sentences: [String] = []
        let range = text.startIndex..<text.endIndex
        
        let tagger = NLTagger(tagSchemes: [.tokenType])
        tagger.string = text
        
        tagger.enumerateTags(in: range, unit: .sentence, scheme: .tokenType, options: []) { _, tokenRange in
            let sentence = String(text[tokenRange]).trimmingCharacters(in: .whitespacesAndNewlines)
            if !sentence.isEmpty {
                sentences.append(sentence)
            }
            return true
        }
        
        if sentences.isEmpty {
            sentences = text.components(separatedBy: CharacterSet(charactersIn: "。.！!？?\n"))
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
        }
        
        return sentences
    }
    
    private func extractAssignee(from text: String) -> String? {
        let patterns = [
            "([\\u4e00-\\u9fa5]{2,3})需要",
            "([\\u4e00-\\u9fa5]{2,3})负责",
            "([\\u4e00-\\u9fa5]{2,3})要",
            "请([\\u4e00-\\u9fa5]{2,3})",
            "@([\\u4e00-\\u9fa5a-zA-Z]+)"
        ]
        
        for pattern in patterns {
            if let range = text.range(of: pattern, options: .regularExpression),
               let matchRange = text.range(of: pattern, options: .regularExpression) {
                let nsRange = NSRange(matchRange, in: text)
                if let regex = try? NSRegularExpression(pattern: pattern),
                   let match = regex.firstMatch(in: text, range: nsRange),
                   let nameRange = Range(match.range(at: 1), in: text) {
                    return String(text[nameRange])
                }
            }
        }
        
        return nil
    }
    
    private func extractDeadline(from text: String) -> Date? {
        let dateFormatter = DateFormatter()
        dateFormatter.locale = Locale(identifier: "zh_CN")
        
        let patterns = [
            "本[一二三四五六日]": 0,
            "下[一二三四五六日]": 7,
            "下周[一二三四五六日]": 7,
            "明天": 1,
            "后天": 2,
            "大后天": 3,
            "今天": 0
        ]
        
        for (pattern, offset) in patterns {
            if text.contains(pattern) {
                let calendar = Calendar.current
                var date = calendar.startOfDay(for: Date())
                
                if pattern.contains("一") { date = calendar.nextDate(after: date, matching: .init(weekday: 2), matchingPolicy: .nextTime) ?? date }
                if pattern.contains("二") { date = calendar.nextDate(after: date, matching: .init(weekday: 3), matchingPolicy: .nextTime) ?? date }
                if pattern.contains("三") { date = calendar.nextDate(after: date, matching: .init(weekday: 4), matchingPolicy: .nextTime) ?? date }
                if pattern.contains("四") { date = calendar.nextDate(after: date, matching: .init(weekday: 5), matchingPolicy: .nextTime) ?? date }
                if pattern.contains("五") { date = calendar.nextDate(after: date, matching: .init(weekday: 6), matchingPolicy: .nextTime) ?? date }
                if pattern.contains("六") { date = calendar.nextDate(after: date, matching: .init(weekday: 7), matchingPolicy: .nextTime) ?? date }
                if pattern.contains("日") || pattern.contains("天") { date = calendar.nextDate(after: date, matching: .init(weekday: 1), matchingPolicy: .nextTime) ?? date }
                
                if pattern.hasPrefix("下") || pattern.hasPrefix("下周") {
                    date = calendar.date(byAdding: .day, value: offset, to: date) ?? date
                }
                
                if pattern == "明天" || pattern == "后天" || pattern == "大后天" || pattern == "今天" {
                    date = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: Date())) ?? date
                }
                
                return date
            }
        }
        
        return nil
    }
    
    private func cleanTodoContent(_ text: String) -> String {
        var content = text
        
        let patternsToRemove = [
            "需要",
            "应该",
            "必须",
            "请",
            "负责",
            "要做",
            "完成",
            "待办",
            "任务",
            "截止.*",
            "本[一二三四五六日]",
            "下[一二三四五六日]",
            "明天",
            "后天",
            "今天"
        ]
        
        for pattern in patternsToRemove {
            if let regex = try? NSRegularExpression(pattern: pattern) {
                let range = NSRange(content.startIndex..., in: content)
                content = regex.stringByReplacingMatches(in: content, range: range, withTemplate: "")
            }
        }
        
        content = content.trimmingCharacters(in: .whitespacesAndNewlines)
        content = content.trimmingCharacters(in: CharacterSet(charactersIn: "，,。.！!？?；;：:"))
        
        return content.count > 2 ? content : ""
    }
}
