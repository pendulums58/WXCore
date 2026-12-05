-- WXDi-P10-036 羅星姫　アンドロメダ
-- 【自】：あなたのアタックフェイズ開始時、以下の２つからあなたの場にあるレベル１のシグニ１体につき１つ選ぶ。
-- ①対戦相手のエナゾーンにカードが２枚以上ある場合、対戦相手は自分のエナゾーンからカード１枚を選びトラッシュに置く。
-- ②あなたのレベル１のシグニ１体を対象とし、次の対戦相手のターン終了時まで、それのパワーを＋10000する。
-- ライフバースト：対戦相手のパワー10000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 같은 것은 두 번 고를 수 없다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local lv1=function(x) return x:IsSigni() and x:GetLevel()==1 end
    local n=math.min(2,Duel.GetMatchingGroup(lv1,tp,LOCATION_SZONE,0,nil):GetCount())
    if n==0 then return end
    for _,i in ipairs(Duel.SelectModes(tp,n,n,aux.Stringid(id,0),aux.Stringid(id,1))) do
      if i==0 then
        local g=Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil)
        if g:GetCount()>=2 then Duel.SendToTrash(Duel.SelectCards(1-tp,g,1,1),REASON_EFFECT) end
      else
        local tc=Duel.SelectTarget(tp,lv1,tp,LOCATION_SZONE,0,1,1,nil):GetFirst()
        if tc then
          -- [まで] 次の対戦相手のターン終了時まで
          local e1=Effect.CreateEffect(e:GetHandler())
          e1:SetType(EFFECT_TYPE_SINGLE)
          e1:SetCode(EFFECT_UPDATE_POWER)
          e1:SetValue(10000)
          e1:SetReset(RESET_PHASE+PHASE_END,2)
          tc:RegisterEffect(e1)
        end
      end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(aux.BanishPowerTarget(10000))
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
