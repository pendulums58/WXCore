-- WXDi-P05-002 DANCE　IN　THE　LANCE (ピース)
-- 【使用条件】あなたの場に緑のルリグが２体以上いる
-- 以下の２つから１つを選ぶ。
-- ①【エナチャージ４】をする。その後、あなたのエナゾーンからカードを２枚まで対象とし、それらを手札に加える。
-- ②あなたの緑のシグニを２体まで対象とし、ターン終了時まで、それらは【ランサー】を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp)
    return Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_GREEN) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>=2
  end)
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  -- 「まで」는 0장도 된다(FAQ 1)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      Duel.EnaCharge(tp,4)
      local g=Duel.SelectTarget(tp,nil,tp,LOCATION_ENA,0,0,2,nil)
      if g:GetCount()>0 then Duel.SendToHand(g) end
      return
    end
    for x in Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_GREEN) end,tp,LOCATION_SZONE,0,0,2,nil):Iter() do
      aux.GrantKeyword(e,x,EFFECT_LANCER)  -- [まで] ターン終了時まで
    end
  end)
  c:RegisterEffect(e1)
end
