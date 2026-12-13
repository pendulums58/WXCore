-- WXDi-P12-055 透魔姫　ウリス//ディソナ
-- 【ハーモニー】ルリグ２体（このシグニが場に出たとき、あなたのアップ状態のルリグ２体をダウンしないかぎり、これをダウンする）
-- 【自】：あなたのアタックフェイズ開始時、このシグニがアップ状態の場合、対戦相手のシグニ１体を対象とし、あなたの手札を１枚選んでもよい。そうした場合、対戦相手は《白2》《赤2》《青2》《緑2》《黒2》《無2》から１つを宣言する。あなたはその選んだカードを捨て、そのカードが宣言されたアイコンを持たない場合、それをバニッシュする。
local s,id=GetID()
s.COLORS={COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}
function s.initial_effect(c)
  aux.AddHarmony(c,aux.Ability(id,0),2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and e:GetHandler():IsUp() end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  -- 색 아이콘: 그 색을 가졌는가(「宣言されたアイコン」은 카드 오른쪽 위 아이콘만, WX05-006 FAQ). 《無2》는 무색 카드(무색 카드는 「無色」 아이콘을 가진다, PR-105 FAQ)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local h=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if h:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    local x=Duel.SelectCards(tp,h,1,1):GetFirst()
    local k=Duel.SelectOption(1-tp,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2),aux.Stringid(id,3),aux.Stringid(id,4),aux.Stringid(id,5))
    local has=k<5 and x:IsColor(s.COLORS[k+1]) or (k==5 and x:GetColor()==0)
    Duel.SendToTrash(x,REASON_EFFECT+REASON_DISCARD)
    if not has and tc and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
