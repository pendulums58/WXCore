-- WX26-P1-007 食器夜行
-- ベット―《コインアイコン》《コインアイコン》《コインアイコン》 / あなたがベットしていた場合、このアーツの使用コストは《無×1》減る。
-- あなたのデッキをシャッフルし、以下を３回行う。
-- 「あなたのデッキの一番上を公開し、以下の２つから１つを選ぶ。①パワーがこの方法で公開されたシグニのパワー以下の対戦相手のシグニ１体を対象とし、それをバニッシュする。公開したカードをデッキの一番下に置く。②カードを１枚引き【エナチャージ１】をする。」
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetBet(3)
  e1:SetBetCost("{G}")
  e1:SetOperation(function(e,tp)
    aux.ShuffleDeck(tp)
    for _=1,3 do
      local top=aux.RevealTop(tp,1):GetFirst()
      local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
      if m==0 then
        if top and top:IsSigni() then
          local pw=top:GetPower()
          local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=pw end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
          if tc then Duel.Banish(tc) end
        end
        if top and top:IsLocation(LOCATION_MDECK) then Duel.SendToDeckBottom(Group.CreateGroup(top),false) end
      else
        Duel.Draw(tp,1)
        Duel.EnaCharge(tp,1)
      end
    end
  end)
  c:RegisterEffect(e1)
end
