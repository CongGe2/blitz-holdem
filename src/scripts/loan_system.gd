## LoanSystem.gd
## 借款系统 — 管理玩家之间的债务

class_name LoanSystem
extends RefCounted

## 单笔借款记录
class Loan extends RefCounted:
    var id: int                     # 唯一ID
    var lender_id: int              # 出借人ID
    var borrower_id: int            # 借款人ID
    var principal: int              # 本金
    var interest: int               # 利息
    var total_due: int              # 应还总额
    var due_in_rounds: int          # 剩余回合数
    var original_due_rounds: int    # 原始期限（用于显示）
    var is_repaid: bool = false
    var created_at_round: int       # 第几局创建的
    
    func _init(p_id: int, p_lender: int, p_borrower: int, p_amount: int, p_round: int):
        id = p_id
        lender_id = p_lender
        borrower_id = p_borrower
        principal = p_amount
        interest = int(p_amount * 0.1)  # 10% 利息
        total_due = principal + interest
        due_in_rounds = 5
        original_due_rounds = 5
        created_at_round = p_round
    
    func get_display_text() -> String:
        return "借款 #%d: %d → %d | 应还: %d | %d回合后到期" % [
            id, principal, total_due, due_in_rounds
        ]
    
    func to_dict() -> Dictionary:
        return {
            "id": id,
            "lender_id": lender_id,
            "borrower_id": borrower_id,
            "principal": principal,
            "interest": interest,
            "total_due": total_due,
            "due_in_rounds": due_in_rounds,
            "is_repaid": is_repaid,
            "created_at_round": created_at_round
        }
    
    static func from_dict(d: Dictionary) -> Loan:
        var loan = Loan.new(
            d.get("id", 0),
            d.get("lender_id", 0),
            d.get("borrower_id", 0),
            d.get("principal", 0),
            d.get("created_at_round", 0)
        )
        loan.interest = d.get("interest", 0)
        loan.total_due = d.get("total_due", 0)
        loan.due_in_rounds = d.get("due_in_rounds", 5)
        loan.is_repaid = d.get("is_repaid", false)
        return loan

## 所有活跃借款
var active_loans: Array[Loan] = []

## 历史记录（已还清或违约）
var history: Array[Loan] = []

## 自增ID
var next_loan_id: int = 1

## 当前局数（用于计算到期）
var current_round: int = 0

## 创建借款
## @return: Dictionary {success: bool, message: String, loan: Loan}
func create_loan(lender_id: int, borrower_id: int, amount: int) -> Dictionary:
    # 验证金额
    if amount < 50:
        return {"success": false, "message": "最低借款金额为 50", "loan": null}
    if amount > 500:
        return {"success": false, "message": "最高借款金额为 500", "loan": null}
    if amount % 50 != 0:
        return {"success": false, "message": "借款金额必须是 50 的倍数", "loan": null}
    if lender_id == borrower_id:
        return {"success": false, "message": "不能向自己借款", "loan": null}
    
    var loan = Loan.new(next_loan_id, lender_id, borrower_id, amount, current_round)
    next_loan_id += 1
    active_loans.append(loan)
    
    return {
        "success": true,
        "message": "借款 #%d 成立: %d (+%d 利息 = %d 应还)" % [loan.id, loan.principal, loan.interest, loan.total_due],
        "loan": loan
    }

## 手动还款（玩家主动提前还款）
## @return: Dictionary {success: bool, message: String}
func repay_loan(loan_id: int, borrower_chips: int) -> Dictionary:
    var loan = get_loan(loan_id)
    if not loan:
        return {"success": false, "message": "借款不存在"}
    if loan.is_repaid:
        return {"success": false, "message": "借款已还清"}
    
    if borrower_chips < loan.total_due:
        return {"success": false, "message": "筹码不足，需要 %d" % loan.total_due}
    
    loan.is_repaid = true
    active_loans.erase(loan)
    history.append(loan)
    
    return {
        "success": true,
        "message": "借款 #%d 已还清，偿还 %d" % [loan.id, loan.total_due]
    }

## 一局结束，处理到期借款
## @return: Array[Dictionary] — 每笔到期借款的处理结果
func process_end_of_round() -> Array[Dictionary]:
    current_round += 1
    var results: Array[Dictionary] = []
    var loans_to_process = active_loans.duplicate()
    
    for loan in loans_to_process:
        loan.due_in_rounds -= 1
        
        if loan.due_in_rounds <= 0:
            # 到期，强制扣款
            var result = {
                "loan_id": loan.id,
                "borrower_id": loan.borrower_id,
                "lender_id": loan.lender_id,
                "amount": loan.total_due,
                "repaid": false,
                "bankrupt": false,
                "message": ""
            }
            
            loan.is_repaid = true
            active_loans.erase(loan)
            history.append(loan)
            
            result["repaid"] = true
            result["message"] = "借款 #%d 到期，自动扣除 %d" % [loan.id, loan.total_due]
            results.append(result)
    
    return results

## 获取指定ID的借款
func get_loan(loan_id: int) -> Loan:
    for loan in active_loans:
        if loan.id == loan_id:
            return loan
    return null

## 获取某人的所有借款（作为借款人）
func get_borrower_loans(player_id: int) -> Array[Loan]:
    var result: Array[Loan] = []
    for loan in active_loans:
        if loan.borrower_id == player_id and not loan.is_repaid:
            result.append(loan)
    return result

## 获取某人的所有出借（作为出借人）
func get_lender_loans(player_id: int) -> Array[Loan]:
    var result: Array[Loan] = []
    for loan in active_loans:
        if loan.lender_id == player_id and not loan.is_repaid:
            result.append(loan)
    return result

## 计算某人当前总债务
func get_total_debt(player_id: int) -> int:
    var total = 0
    for loan in active_loans:
        if loan.borrower_id == player_id and not loan.is_repaid:
            total += loan.total_due
    return total

## 计算某人当前总债权
func get_total_credit(player_id: int) -> int:
    var total = 0
    for loan in active_loans:
        if loan.lender_id == player_id and not loan.is_repaid:
            total += loan.total_due
    return total

## 获取某人净额（债权 - 债务）
func get_net_position(player_id: int) -> int:
    return get_total_credit(player_id) - get_total_debt(player_id)

## 某人是否即将破产（有到期债务且筹码不足）
func is_about_to_bankrupt(player_id: int, chips: int) -> bool:
    for loan in active_loans:
        if loan.borrower_id == player_id and not loan.is_repaid:
            if loan.due_in_rounds <= 1 and chips < loan.total_due:
                return true
    return false

## 序列化
func to_dict() -> Dictionary:
    var active_dicts = []
    for loan in active_loans:
        active_dicts.append(loan.to_dict())
    var history_dicts = []
    for loan in history:
        history_dicts.append(loan.to_dict())
    
    return {
        "active_loans": active_dicts,
        "history": history_dicts,
        "next_loan_id": next_loan_id,
        "current_round": current_round
    }

## 重置
func reset() -> void:
    active_loans.clear()
    history.clear()
    next_loan_id = 1
    current_round = 0
