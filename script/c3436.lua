-- WX24-P2-014 満月の使徒　小湊るう子
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に＜悪魔＞のシグニがある場合、カードを１枚引く。＜天使＞のシグニがある場合、【エナチャージ１】をする。
-- 【起】《ゲーム１回》夢限の理《ダウン》：対戦相手のセンタールリグがレベル３以上の場合、各プレイヤーは自分の手札とシグニゾーンとエナゾーンとトラッシュにある、すべてのクラフトをゲームから除外し、すべてのカードをデッキに加えてシャッフルし、カードを６枚引く。このターン、対戦相手はダメージを受けない。
local s,id=GetID()
local function has(tp,race) return Duel.GetMatchingGroup(aux.ClassFilter(0,race),tp,LOCATION_SIGNI,0,nil):GetCount()>0 end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and (has(tp,RACE_AKUMA) or has(tp,RACE_TENSHI)) end)
  e1:SetOperation(function(e,tp)
    if has(tp,RACE_AKUMA) then Duel.Draw(tp,1) end
    if has(tp,RACE_TENSHI) then Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetCost(aux.SelfDownCost)
  e2:SetOperation(function(e,tp)
    local oc=Duel.GetMatchingGroup(nil,tp,0,LOCATION_LRIG,nil):GetFirst()
    if oc and oc:GetLevel()>=3 then
      for _,p in ipairs{tp,1-tp} do
        -- 시그니 존의 카드(아래 카드 포함). 【ゲート】·【ウィルス】는 카드가 아니라 남는다(FAQ 1)
        local g=Duel.GetMatchingGroup(nil,p,LOCATION_HAND+LOCATION_SIGNI+LOCATION_ENA+LOCATION_TRASH,0,nil)
        for x in Duel.GetMatchingGroup(nil,p,LOCATION_SIGNI,0,nil):Iter() do g:Merge(x:GetAttachedGroup()) g:Merge(x:GetUnderGroup()) end
        local craft=g:Filter(function(x) return x:IsType(TYPE_CRAFT) end,nil)
        if craft:GetCount()>0 then Duel.Exclude(craft) end
        Duel.SendToDeckShuffle(g:Filter(function(x) return not x:IsType(TYPE_CRAFT) end,nil),p)
        Duel.Draw(p,6)
      end
    end
    -- [の間] 「このターン」: 앞 문장의 조건과 따로(레벨 3 미만이어도 붙는다)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_NO_DAMAGE)
    e1:SetTargetRange(0,1)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
